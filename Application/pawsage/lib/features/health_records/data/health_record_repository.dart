import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_format.dart';
import '../domain/health_record.dart';

/// Only Supabase calls for health records. The database rules (RLS) make sure
/// an owner can only read and add records of their own pets.
class HealthRecordRepository {
  HealthRecordRepository(this._client);

  final SupabaseClient _client;

  /// The timeline of one pet: newest date first.
  /// If two entries have the same date, the one saved later comes first.
  Future<List<HealthRecord>> getTimeline(String petId) async {
    try {
      final owner = _client.auth.currentUser;
      if (owner == null) {
        throw const AppException('Please sign in again.', title: 'Signed out');
      }
      // Verify the pet belongs to the active owner before showing its history.
      final ownPet = await _client.from('pets').select('id')
          .eq('id', petId).eq('owner_id', owner.id).maybeSingle();
      if (ownPet == null) {
        throw const AppException('This pet could not be found.', title: 'Not found');
      }
      final rows = await _client
          .from('health_records')
          .select()
          .eq('pet_id', petId)
          .order('record_date', ascending: false)
          .order('created_at', ascending: false);
      final vaccines = await _client.from('vaccination_records')
          .select('id, pet_id, vaccine_name, dose_date, next_due_date, notes, veterinarian_name, clinic_name, record_source, created_at')
          .eq('pet_id', petId).eq('created_by', owner.id);
      final records = <HealthRecord>[
        ...rows.map(HealthRecord.fromMap),
        for (final v in vaccines)
          HealthRecord(
            id: v['id'] as String,
            petId: petId,
            type: RecordType.dose,
            date: DateTime.parse(v['dose_date'] as String),
            createdAt: DateTime.parse(v['created_at'] as String),
            title: v['vaccine_name'] as String,
            details: [
              if (v['next_due_date'] != null) 'Next due: ${v['next_due_date']}',
              if (v['veterinarian_name'] != null) 'Vet: ${v['veterinarian_name']}',
              if (v['clinic_name'] != null) 'Clinic: ${v['clinic_name']}',
              if (v['notes'] != null) v['notes'] as String,
            ].join('\n'),
            source: RecordSource.owner,
            isVaccination: true,
            entryMethod: v['record_source'] == 'scanned' ? 'Scanned card' : 'Manual entry',
          ),
      ];
      return sortHealthRecords(records);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<HealthRecord> getRecord(String recordId) async {
    try {
      final row = await _client
          .from('health_records')
          .select()
          .eq('id', recordId)
          .maybeSingle();
      // Another owner's record also gives null, so nothing is leaked.
      if (row == null) {
        throw const AppException(
          'This record could not be found.',
          title: 'Not found',
        );
      }
      return HealthRecord.fromMap(row);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<void> addRecord({
    required String petId,
    required RecordType type,
    required DateTime date,
    required String title,
    required String details,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw const AppException(
          'Please sign in again.',
          title: 'Signed out',
        );
      }
      await _client.from('health_records').insert({
        'pet_id': petId,
        'record_type': type.name,
        'record_date': toDbDate(date),
        'title': title.trim(),
        'details': details.trim(),
        // The owner is the source. The database also checks this.
        'source': RecordSource.owner.name,
        'created_by': user.id,
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }
}

