import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/appointment_management/domain/entities/appointment_request.dart';
import 'package:pawsage/features/appointment_management/presentation/providers/appointment_providers.dart';
import 'package:pawsage/features/appointment_management/presentation/screens/appointment_management_screen.dart';

AppointmentRequest request(String status) => AppointmentRequest(
  id: '00000000-0000-0000-0000-000000000001',
  ownerId: '00000000-0000-0000-0000-000000000002',
  vetId: '00000000-0000-0000-0000-000000000003',
  petId: '00000000-0000-0000-0000-000000000004',
  reason: 'Checkup',
  status: status,
  createdAt: DateTime.utc(2026, 12, 30),
  appointmentAt: status == 'accepted' ? DateTime.utc(2030, 1, 1, 9) : null,
);

void main() {
  testWidgets('owner sees status and reschedule/cancel actions', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      managedAppointmentsRealtimeProvider(false).overrideWith((ref) {}),
      managedAppointmentsProvider(false).overrideWith((ref) async => [request('accepted')]),
    ], child: const MaterialApp(home: AppointmentManagementScreen(isVet: false))));
    await tester.pumpAndSettle();
    expect(find.text('Status: ACCEPTED'), findsOneWidget);
    expect(find.text('Reschedule'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Accept & set time'), findsNothing);
  });

  testWidgets('vet sees availability and pending actions', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      managedAppointmentsRealtimeProvider(true).overrideWith((ref) {}),
      myAvailabilityProvider.overrideWith((ref) async => <DateTime>[]),
      managedAppointmentsProvider(true).overrideWith((ref) async => [request('pending')]),
    ], child: const MaterialApp(home: AppointmentManagementScreen(isVet: true))));
    await tester.pumpAndSettle();
    expect(find.text('Add 30-minute slot'), findsOneWidget);
    expect(find.text('Accept & set time'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('owner cannot accept pending request or manage slots', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      managedAppointmentsRealtimeProvider(false).overrideWith((ref) {}),
      managedAppointmentsProvider(false).overrideWith((ref) async => [request('pending')]),
    ], child: const MaterialApp(home: AppointmentManagementScreen(isVet: false))));
    await tester.pumpAndSettle();
    expect(find.text('Status: PENDING'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Accept & set time'), findsNothing);
    expect(find.text('Add 30-minute slot'), findsNothing);
  });
}
