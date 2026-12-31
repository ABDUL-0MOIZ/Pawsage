import '../../domain/entities/pet.dart';
import '../../domain/repositories/pet_repository.dart';

/// DEMO data. Supabase ki pets table ban jaye to is ki jagah asli repository.
class MockPetRepository implements PetRepository {
  @override
  Future<List<Pet>> fetchPets() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final now = DateTime.now();

    return [
      Pet(
        id: 'pet-1',
        name: 'Milo',
        species: PetSpecies.dog,
        breed: 'Golden Retriever',
        ageText: '3 years',
        weightKg: 24,
        nextVaccine: VaccineDue(
          name: 'Rabies booster',
          dueDate: now.add(const Duration(days: 9)),
          lastGiven: now.subtract(const Duration(days: 356)),
        ),
      ),
      const Pet(
        id: 'pet-2',
        name: 'Luna',
        species: PetSpecies.cat,
        breed: 'Persian',
        ageText: '2 years',
        weightKg: 4.2,
        nextVaccine: VaccineDue(name: 'FVRCP'),
      ),
    ];
  }
}
