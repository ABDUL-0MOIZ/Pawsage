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
    String recordSource = 'manual',
    DateTime? nextDueDate,
    String? veterinarianName,
    String? clinicName,
    String? notes,
  }) {
    return _remote.saveManualVaccination(
      petId: petId,
      vaccineName: vaccineName,
      doseDate: doseDate,
      recordSource: recordSource,
      nextDueDate: nextDueDate,
      veterinarianName: veterinarianName,
      clinicName: clinicName,
      notes: notes,
    );
  }

  @override
  Future<List<VaccinationRecord>> getOwnerVaccinationRecords() =>
      _remote.getOwnerVaccinationRecords();
}

