import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/features/appointment_management/presentation/providers/appointment_providers.dart';
import '../lib/features/appointment_management/presentation/screens/appointment_management_screen.dart';

void main() {
  testWidgets('owner sees status and reschedule/cancel actions', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      managedAppointmentsProvider(false).overrideWith((ref) async => [
        {'id': 'request', 'vet_id': 'vet', 'reason': 'Checkup', 'status': 'accepted', 'appointment_at': '2030-01-01T09:00:00Z'},
      ]),
    ], child: const MaterialApp(home: AppointmentManagementScreen(isVet: false))));
    await tester.pumpAndSettle();
    expect(find.text('Status: accepted'), findsOneWidget);
    expect(find.text('Reschedule'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
  });
  testWidgets('vet sees availability and pending actions', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      myAvailabilityProvider.overrideWith((ref) async => <DateTime>[]),
      managedAppointmentsProvider(true).overrideWith((ref) async => [
        {'id': 'request', 'vet_id': 'vet', 'reason': 'Checkup', 'status': 'pending', 'appointment_at': null},
      ]),
    ], child: const MaterialApp(home: AppointmentManagementScreen(isVet: true))));
    await tester.pumpAndSettle();
    expect(find.text('Add 30-minute slot'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });
}
