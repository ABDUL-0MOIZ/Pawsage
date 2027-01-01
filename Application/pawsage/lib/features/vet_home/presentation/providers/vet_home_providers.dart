import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../appointment_management/domain/entities/appointment_request.dart';
import '../../../appointment_management/presentation/providers/appointment_providers.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/vet_dashboard.dart';

VetDashboard dashboardFromRequests(List<AppointmentRequest> rows, DateTime now) {
  Appointment item(AppointmentRequest row) => Appointment(
    id: row.id,
    petName: 'Pet ${row.petId.length > 8 ? row.petId.substring(0, 8) : row.petId}',
    breed: row.reason,
    ageText: '',
    ownerName: 'Pet owner',
    time: (row.appointmentAt ?? row.createdAt).toLocal(),
    status: row.status == 'accepted' ? AppointmentStatus.confirmed
        : AppointmentStatus.pending,
  );
  final local = now.toLocal();
  bool today(DateTime time) {
    final t = time.toLocal();
    return t.year == local.year && t.month == local.month && t.day == local.day;
  }
  return VetDashboard(
    requests: rows.where((r) => r.status == 'pending').map(item).toList(),
    schedule: rows.where((r) => r.status == 'accepted' &&
        r.appointmentAt != null && today(r.appointmentAt!)).map(item).toList()
      ..sort((a, b) => a.time.compareTo(b.time)),
    completed: rows.where((r) => r.status == 'completed').length,
    prescriptions: 0,
  );
}

class VetDashboardNotifier extends AsyncNotifier<VetDashboard> {
  @override
  Future<VetDashboard> build() async {
    ref.watch(managedAppointmentsRealtimeProvider(true));
    final rows = await ref.watch(managedAppointmentsProvider(true).future);
    return dashboardFromRequests(rows, DateTime.now());
  }

  Future<void> reload() async {
    ref.invalidate(managedAppointmentsProvider(true));
    ref.invalidateSelf();
    await future;
  }
}

final vetDashboardProvider =
    AsyncNotifierProvider<VetDashboardNotifier, VetDashboard>(
  VetDashboardNotifier.new,
);
