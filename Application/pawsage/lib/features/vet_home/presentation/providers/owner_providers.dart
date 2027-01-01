import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../owner_home/data/pet_store.dart' as store;
import '../../../owner_home/domain/entities/pet.dart';

class PetsNotifier extends AsyncNotifier<List<Pet>> {
  @override
  Future<List<Pet>> build() async {
    final user = await ref.watch(currentUserProvider.future);
    if (user == null) throw StateError('Please sign in again.');
    final ownerId = user.id;
    final rows = await ref.watch(store.petStoreProvider(ownerId)).load();

    return rows.map((row) {
      final age = row.age.toDouble();
      return Pet(
        id: row.id,
        name: row.name,
        species: row.species.toLowerCase() == 'dog'
            ? PetSpecies.dog
            : PetSpecies.cat,
        breed: row.breed,
        ageText: '${age == age.roundToDouble() ? age.toInt() : age} years',
        weightKg: row.weight.toDouble(),
        photoUrl: null,
      );
    }).toList();
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

final petsProvider =
    AsyncNotifierProvider<PetsNotifier, List<Pet>>(PetsNotifier.new);

class SelectedPetId extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String id) => state = id;
}

final selectedPetIdProvider =
    NotifierProvider<SelectedPetId, String?>(SelectedPetId.new);

final selectedPetProvider = Provider<Pet?>((ref) {
  final pets = ref.watch(petsProvider).value;
  if (pets == null || pets.isEmpty) return null;
  final id = ref.watch(selectedPetIdProvider);
  return pets.firstWhere((p) => p.id == id, orElse: () => pets.first);
});
