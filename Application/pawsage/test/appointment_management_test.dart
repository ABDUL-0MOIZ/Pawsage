import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/appointment_management/domain/entities/appointment_request.dart';
import 'package:pawsage/features/appointment_management/presentation/providers/appointment_providers.dart';
import 'package:pawsage/features/appointment_management/presentation/screens/appointment_management_screen.dart';
import 'package:pawsage/features/owner_home/presentation/screens/appointments_screen.dart';
import 'package:pawsage/features/vet_home/presentation/screens/vet_appointments_tab.dart';

void main() {
  testWidgets('Vet appointment management shows availability and pending actions',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        managedAppointmentsRealtimeProvider(true).overrideWith((ref) {}),
        managedAppointmentsProvider(true).overrideWith((ref) async => [
          AppointmentRequest(
            id: 'request-1',
            ownerId: 'owner-1',
            vetId: 'vet-1',
            petId: '12345678-pet',
            reason: 'Routine checkup',
            status: 'pending',
            createdAt: DateTime(2026),
          ),
        ]),
        myAvailabilityProvider.overrideWith((ref) async => <DateTime>[]),
      ],
      child: const MaterialApp(home: VetAppointmentsTab()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Add 30-minute slot'), findsOneWidget);
    expect(find.text('Routine checkup'), findsOneWidget);
    expect(find.text('Accept & set time'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('Owner can open appointment management from appointment history',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ownerAppointmentsRealtimeProvider.overrideWith((ref) {}),
        ownerAppointmentsProvider.overrideWith((ref) async => []),
        managedAppointmentsRealtimeProvider(false).overrideWith((ref) {}),
        managedAppointmentsProvider(false).overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: AppointmentsScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentManagementScreen), findsOneWidget);
    expect(find.text('No appointment requests yet.'), findsOneWidget);
    expect(find.text('Add 30-minute slot'), findsNothing);
  });
}
