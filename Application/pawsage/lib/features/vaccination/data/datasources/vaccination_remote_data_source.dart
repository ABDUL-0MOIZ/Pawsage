import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/db_tabels.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../../domain/entities/vaccination_record.dart';
import '../../domain/services/vaccination_duplicate_checker.dart';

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
        .select('id, name, species, breed, date_of_birth, image_url')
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
    Uint8List? evidenceBytes,
    String? evidenceExtension,
    String? evidenceMimeType,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    String? evidencePath;
    final storage = _client.storage.from('vaccination-cards');
    try {
      if (evidenceBytes != null) {
        final extension = (evidenceExtension ?? 'jpg').toLowerCase();
        if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
          throw ArgumentError(
            'Only JPG, PNG, or WEBP evidence images are supported.',
          );
        }
        evidencePath =
            '${user.id}/$petId/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await storage.uploadBinary(
          evidencePath,
          evidenceBytes,
          fileOptions: FileOptions(
            contentType: evidenceMimeType ??
                (extension == 'png'
                    ? 'image/png'
                    : extension == 'webp'
                        ? 'image/webp'
                        : 'image/jpeg'),
            upsert: false,
          ),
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
        'source_image_path': evidencePath,
      });
    } catch (_) {
      if (evidencePath != null) {
        try {
          await storage.remove([evidencePath]);
        } catch (_) {
          // Keep the original save error if cleanup also fails.
        }
      }
      rethrow;
    }
  }

  Future<bool> hasDuplicateVaccination({
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
  }) async {
    final rows = await _client
        .from(DbTables.vaccinationRecords)
        .select(
          'id, pet_id, vaccine_name, dose_date, is_owner_reported',
        )
        .eq('pet_id', petId)
        .eq('dose_date', _dateOnly(doseDate));

    final records = rows
        .map((row) => VaccinationRecord.fromMap(row))
        .toList(growable: false);

    return VaccinationDuplicateChecker.isDuplicate(
      existingRecords: records,
      petId: petId,
      vaccineName: vaccineName,
      doseDate: doseDate,
    );
  }

  Future<String> createEvidenceSignedUrl(String path) {
    return _client.storage.from('vaccination-cards').createSignedUrl(path, 300);
  }

  Future<List<VaccinationRecord>> getOwnerVaccinationRecords() async {
    if (_client.auth.currentUser == null) {
      throw const AuthException(
        'Please sign in to view vaccination records.',
      );
    }

    final rows = await _client
        .from(DbTables.vaccinationRecords)
        .select(
          'id, pet_id, vaccine_name, dose_date, next_due_date, '
          'veterinarian_name, clinic_name, notes, record_source, '
          'is_owner_reported, source_image_path, pet:pets!inner(name)',
        )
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
