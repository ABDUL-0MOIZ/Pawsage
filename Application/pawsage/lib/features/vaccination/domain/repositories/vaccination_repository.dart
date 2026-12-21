import '../entities/vaccination_pet.dart';
import '../entities/vaccination_record.dart';

abstract class VaccinationRepository {
  Future<List<VaccinationPet>> getOwnerPets();

  Future<void> saveManualVaccination({
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
    String recordSource = 'manual',
    DateTime? nextDueDate,
    String? veterinarianName,
    String? clinicName,
    String? notes,
  });

  Future<List<VaccinationRecord>> getOwnerVaccinationRecords();
}

