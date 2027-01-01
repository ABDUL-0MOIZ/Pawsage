import 'dart:typed_data';

import '../entities/vaccination_pet.dart';
import '../entities/vaccination_record.dart';

abstract class VaccinationRepository {
  Future<List<VaccinationPet>> getOwnerPets();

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
  });

  Future<bool> hasDuplicateVaccination({
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
  });

  Future<String> createEvidenceSignedUrl(String path);

  Future<List<VaccinationRecord>> getOwnerVaccinationRecords();
}
