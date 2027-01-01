import 'dart:typed_data';

import '../../domain/entities/vaccination_pet.dart';
import '../../domain/entities/vaccination_record.dart';
import '../../domain/repositories/vaccination_repository.dart';
import '../datasources/vaccination_remote_data_source.dart';

class VaccinationRepositoryImpl implements VaccinationRepository {
  VaccinationRepositoryImpl(this._remote);

  final VaccinationRemoteDataSource _remote;

  @override
  Future<List<VaccinationPet>> getOwnerPets() => _remote.getOwnerPets();

  @override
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
  }) {
    return _remote.saveManualVaccination(
      petId: petId,
      vaccineName: vaccineName,
      doseDate: doseDate,
      nextDueDate: nextDueDate,
      veterinarianName: veterinarianName,
      clinicName: clinicName,
      notes: notes,
      evidenceBytes: evidenceBytes,
      evidenceExtension: evidenceExtension,
      evidenceMimeType: evidenceMimeType,
    );
  }

  @override
  Future<bool> hasDuplicateVaccination({
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
  }) =>
      _remote.hasDuplicateVaccination(
        petId: petId,
        vaccineName: vaccineName,
        doseDate: doseDate,
      );

  @override
  Future<String> createEvidenceSignedUrl(String path) =>
      _remote.createEvidenceSignedUrl(path);

  @override
  Future<List<VaccinationRecord>> getOwnerVaccinationRecords() =>
      _remote.getOwnerVaccinationRecords();
}
