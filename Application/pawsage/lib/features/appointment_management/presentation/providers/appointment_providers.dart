import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/appointment_remote_data_source.dart';
import '../../data/repositories/appointment_repository_impl.dart';
import '../../domain/entities/appointment_request.dart';
import '../../domain/repositories/appointment_repository.dart';

final appointmentRemoteDataSourceProvider =
    Provider<AppointmentRemoteDataSource>(
  (ref) => AppointmentRemoteDataSource(ref.watch(supabaseProvider)),
);

final appointmentRepositoryProvider = Provider<AppointmentRepository>(
  (ref) => AppointmentRepositoryImpl(
    ref.watch(appointmentRemoteDataSourceProvider),
  ),
);

final managedAppointmentsProvider = FutureProvider.autoDispose
    .family<List<AppointmentRequest>, bool>((ref, isVet) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Sign in required');
  return ref.watch(appointmentRepositoryProvider).getRequests(
        userId: user.id,
        isVet: isVet,
      );
});

final myAvailabilityProvider =
    FutureProvider.autoDispose<List<DateTime>>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Sign in required');
  return ref
      .watch(appointmentRepositoryProvider)
      .getSlots(user.id, includeBooked: true);
});
