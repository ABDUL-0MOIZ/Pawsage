import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../owner_home/data/pet_store.dart' as pet_store;
import '../../data/health_record_repository.dart';
import '../../domain/health_record.dart';

final healthRecordRepositoryProvider = Provider<HealthRecordRepository>(
  (ref) => HealthRecordRepository(ref.watch(supabaseProvider)),
);

final healthPetProvider =
    FutureProvider.autoDispose.family<pet_store.Pet, String>((ref, petId) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Please sign in again.');
  final pets = await ref.watch(pet_store.petStoreProvider(user.id)).load();
  return pets.firstWhere(
    (pet) => pet.id == petId,
    orElse: () => throw StateError('This pet could not be found.'),
  );
});

final timelineProvider =
    FutureProvider.autoDispose.family<List<HealthRecord>, String>(
  (ref, petId) {
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(healthRecordRepositoryProvider).getTimeline(petId);
  },
  retry: (retryCount, error) => null,
);

final recordProvider = FutureProvider.autoDispose.family<HealthRecord, String>(
  (ref, recordId) {
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(healthRecordRepositoryProvider).getRecord(recordId);
  },
  retry: (retryCount, error) => null,
);
