import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/owner_home/presentation/screens/owner_home_screen.dart';
import 'package:pawsage/features/vaccination/domain/entities/vaccination_record.dart';
import 'package:pawsage/features/vaccination/presentation/providers/vaccination_providers.dart';
import 'husnain_pet_test.dart' show pets;

void main() {
  testWidgets('Dashboard filters reminders by pet and opens Add Pet', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        vaccinationRecordsProvider.overrideWith((ref) async => [
          VaccinationRecord(
            id: 'r1', petId: 'a', petName: 'Milo', vaccineName: 'Test dose',
            doseDate: DateTime(2025), nextDueDate: DateTime(2025, 2),
            isOwnerReported: true,
          ),
        ]),
      ],
      child: MaterialApp(home: OwnerWorkspace(
        ownerName: 'Owner', store: pets(), signOut: () async {},
      )),
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('Test dose'), findsOneWidget);
    final manage = find.widgetWithText(TextButton, 'Manage');
    expect(manage, findsOneWidget);
    final screenWidth = t.view.physicalSize.width / t.view.devicePixelRatio;
    expect(t.getRect(manage).right, lessThanOrEqualTo(screenWidth - 32));
    await t.tap(find.text('Bruno').first);
    await t.pumpAndSettle();
    expect(find.textContaining('Test dose'), findsNothing);
    expect(find.textContaining('first dose for Bruno'), findsOneWidget);
    await t.tap(find.byType(FloatingActionButton));
    await t.pumpAndSettle();
    expect(find.byType(Form), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.textContaining('first dose for Bruno'), findsOneWidget);
  });
}
