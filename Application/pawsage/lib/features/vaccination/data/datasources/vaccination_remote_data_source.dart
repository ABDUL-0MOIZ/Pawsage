import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/db_tabels.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../../domain/entities/vaccination_record.dart';

class VaccinationRemoteDataSource {
  VaccinationRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<VaccinationPet>> getOwnerPets() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to choose a pet.');
    }

    final rows = await _client
        .from(DbTables.pets)
        .select('id, name, species, breed, image_url')
        .eq('owner_id', user.id)
        .order('created_at', ascending: false);

    return rows
        .map((row) => VaccinationPet.fromMap(row))
        .toList(growable: false);
  }

  Future<void> saveManualVaccination({
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
    DateTime? nextDueDate,
    String? veterinarianName,
    String? clinicName,
    String? notes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    await _client.from(DbTables.vaccinationRecords).insert({
      'pet_id': petId,
      'vaccine_name': vaccineName.trim(),
      'dose_date': _dateOnly(doseDate),
      'next_due_date': nextDueDate == null ? null : _dateOnly(nextDueDate),
      'veterinarian_name': _nullableText(veterinarianName),
      'clinic_name': _nullableText(clinicName),
      'notes': _nullableText(notes),
      'record_source': 'manual',
      'is_owner_reported': true,
      'created_by': user.id,
    });
  }

  Future<List<VaccinationRecord>> getOwnerVaccinationRecords() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Please sign in to view vaccination records.',
      );
    }

    final rows = await _client
        .from(DbTables.vaccinationRecords)
        .select(
          'id, pet_id, vaccine_name, dose_date, next_due_date, '
          'veterinarian_name, clinic_name, notes, record_source, '
          'is_owner_reported, pet:pets!inner(name)',
        )
        .eq('created_by', user.id)
        .order('next_due_date', ascending: true, nullsFirst: false)
        .order('dose_date', ascending: false);

    return rows
        .map((row) => VaccinationRecord.fromMap(row))
        .toList(growable: false);
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String? _nullableText(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
