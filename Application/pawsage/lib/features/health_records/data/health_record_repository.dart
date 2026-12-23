import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/db_tabels.dart';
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
      final rows = await _client
          .from(DbTables.healthRecords)
          .select()
          .eq('pet_id', petId)
          .order('record_date', ascending: false)
          .order('created_at', ascending: false);
      return rows.map(HealthRecord.fromMap).toList();
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<HealthRecord> getRecord(String recordId) async {
    try {
      final row = await _client
          .from(DbTables.healthRecords)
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
      await _client.from(DbTables.healthRecords).insert({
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
