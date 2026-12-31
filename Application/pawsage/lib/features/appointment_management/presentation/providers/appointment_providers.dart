import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

final managedAppointmentsRealtimeProvider =
    Provider.autoDispose.family<void, bool>((ref, isVet) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return;

  final client = ref.watch(supabaseProvider);
  final channel = client
      .channel('managed-appointments-${isVet ? 'vet' : 'owner'}-${user.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'consultation_requests',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: isVet ? 'vet_id' : 'owner_id',
          value: user.id,
        ),
        callback: (_) => ref.invalidate(managedAppointmentsProvider(isVet)),
      )
      .subscribe();

  ref.onDispose(() => client.removeChannel(channel));
});
