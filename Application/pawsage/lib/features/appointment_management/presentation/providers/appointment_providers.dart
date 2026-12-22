import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/appointment_repository.dart';

final appointmentRepositoryProvider = Provider((ref) => AppointmentRepository(ref.watch(supabaseProvider)));
final managedAppointmentsProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, bool>((ref, vet) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Sign in required');
  return ref.watch(appointmentRepositoryProvider).requests(user.id, vet: vet);
});
final myAvailabilityProvider = FutureProvider.autoDispose<List<DateTime>>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Sign in required');
  return ref.watch(appointmentRepositoryProvider).slots(user.id, all: true);
});
