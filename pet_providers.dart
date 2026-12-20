import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/pet_repository.dart';
import '../../domain/pet.dart';

final petRepositoryProvider = Provider<PetRepository>(
  (ref) => PetRepository(ref.watch(supabaseProvider)),
);

/// All pets of the signed-in owner.
final myPetsProvider = FutureProvider.autoDispose<List<Pet>>(
  (ref) {
    // Reload if a different person signs in on this phone.
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(petRepositoryProvider).getMyPets();
  },
  retry: (retryCount, error) => null,
);

/// One pet, by id. Gives an error if the pet is not the owner's.
final petProvider = FutureProvider.autoDispose.family<Pet, String>(
  (ref, petId) {
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(petRepositoryProvider).getPet(petId);
  },
  retry: (retryCount, error) => null,
);
