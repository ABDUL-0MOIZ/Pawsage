import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/appointment_management/domain/entities/appointment_request.dart';
import 'package:pawsage/features/vet_home/presentation/providers/vet_home_providers.dart';

void main() {
  test('Vet dashboard uses real requests and only today’s accepted slots', () {
    final now = DateTime(2027, 1, 1, 9);
    AppointmentRequest row(String id, String status, DateTime? time) =>
        AppointmentRequest(id: id, ownerId: 'owner', vetId: 'vet',
          petId: 'pet', reason: 'Checkup', status: status,
          createdAt: now, appointmentAt: time);
    final dashboard = dashboardFromRequests([
      row('pending', 'pending', null),
      row('today', 'accepted', now.add(const Duration(hours: 1))),
      row('tomorrow', 'accepted', now.add(const Duration(days: 1))),
      row('done', 'completed', now),
      row('cancelled', 'cancelled', now),
    ], now);
    expect(dashboard.requests.map((r) => r.id), ['pending']);
    expect(dashboard.schedule.map((r) => r.id), ['today']);
    expect(dashboard.completed, 1);
    expect(dashboard.pending, 1);
  });
}
