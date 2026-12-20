import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../owner_home/data/repositories/mock_pet_repository.dart';
import '../../../owner_home/domain/entities/pet.dart';
import '../../../owner_home/domain/repositories/pet_repository.dart';


// TODO: asli Supabase repository yahan lagani hai
final petRepositoryProvider = Provider<PetRepository>(
  (ref) => MockPetRepository(),
);

class PetsNotifier extends AsyncNotifier<List<Pet>> {
  @override
  Future<List<Pet>> build() {
    // Doosra owner login kare to purane pets na dikhein
    ref.watch(currentUserProvider.select((user) => user.value?.id));
    return ref.read(petRepositoryProvider).fetchPets();
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

final petsProvider =
    AsyncNotifierProvider<PetsNotifier, List<Pet>>(PetsNotifier.new);

/// AM-02: owner jis pet ko chune, symptom/booking/health screens usi ke naam par chalein.
class SelectedPetId extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String id) => state = id;
}

final selectedPetIdProvider =
    NotifierProvider<SelectedPetId, String?>(SelectedPetId.new);

/// Chuna hua pet. Kuch na chuna ho to pehla pet.
final selectedPetProvider = Provider<Pet?>((ref) {
  final pets = ref.watch(petsProvider).value;
  if (pets == null || pets.isEmpty) return null;
  final id = ref.watch(selectedPetIdProvider);
  return pets.firstWhere((p) => p.id == id, orElse: () => pets.first);
});
