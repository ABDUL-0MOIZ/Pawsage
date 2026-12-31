import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/mock_vet_home_repository.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/vet_dashboard.dart';
import '../../domain/repositories/vet_home_repository.dart';

// TODO: asli Supabase repository yahan lagani hai
final vetHomeRepositoryProvider = Provider<VetHomeRepository>(
  (ref) => MockVetHomeRepository(),
);

class VetDashboardNotifier extends AsyncNotifier<VetDashboard> {
  @override
  Future<VetDashboard> build() {
    // Doosra vet login kare to purana dashboard na dikhe
    ref.watch(currentUserProvider.select((user) => user.value?.id));
    return ref.read(vetHomeRepositoryProvider).fetchDashboard();
  }

  Future<void> respond(Appointment appointment, {required bool accept}) async {
    await ref
        .read(vetHomeRepositoryProvider)
        .respond(appointment.id, accept: accept);
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.afterResponse(appointment, accept: accept));
    }
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

final vetDashboardProvider =
    AsyncNotifierProvider<VetDashboardNotifier, VetDashboard>(
  VetDashboardNotifier.new,
);
