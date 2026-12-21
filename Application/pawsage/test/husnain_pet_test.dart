import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pawsage/core/theme/app_theme.dart';
import 'package:pawsage/features/owner_home/presentation/screens/pet_management_screen.dart';
import 'package:pawsage/preview_husnain.dart' show Preview, PreviewStore;

Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> back(WidgetTester t) async {
  await t.tap(find.byType(BackButton));
  await t.pumpAndSettle();
}

Future<void> start(
  WidgetTester t,
  PreviewStore db, {
  double scale = 1,
  PetAction? schedule,
}) async {
  t.view.physicalSize = const Size(360, 740);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 740),
          textScaler: TextScaler.linear(scale),
        ),
        child: OwnerWorkspace(
          store: db,
          signOut: () async {},
          onSchedule: schedule,
          choosePhoto: () async => XFile.fromData(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
            ),
            path: 'cat.png',
            name: 'cat.png',
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

PreviewStore pets() {
  final db = PreviewStore();
  for (final (id, name, species) in [
    ('a', 'Milo', 'Cat'),
    ('b', 'Bruno', 'Dog'),
  ]) {
    db.rows[id] = {
      'id': id,
      'name': name,
      'species': species,
      'breed': 'Mixed',
      'age': 3,
      'weight': 4.5,
    };
  }
  return db;
}

void main() {
  testWidgets('Preview opens with samples and returns to an empty store', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const Preview()),
    );
    await tap(t, 'Start with Milo and Bruno');
    expect(find.text('Care for Milo'), findsOneWidget);
    await tap(t, 'Sign Out');
    await tap(t, 'Start with no pets');
    expect(find.text('Add your first pet'), findsOneWidget);
  });
  testWidgets('S1-3 / large labels and validation remain usable', (t) async {
    await start(t, PreviewStore(), scale: 2);
    await tap(t, 'Add Pet');
    await tap(t, 'Save Pet');
    expect(find.text('Enter Pet Name'), findsOneWidget);
    expect(find.text('Enter Weight in kg'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('S1-10 / create first dog with units and validation', (t) async {
    final db = PreviewStore();
    await start(t, db);
    await tap(t, 'Add Pet');
    await tap(t, 'Dog');
    for (final (i, v) in ['Bruno', 'Mixed', '-1', '0'].indexed) {
      await t.enterText(find.byType(TextFormField).at(i), v);
    }
    await tap(t, 'Save Pet');
    expect(db.rows, isEmpty);
    expect(find.textContaining('greater than zero'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(2), '0.5');
    await t.enterText(find.byType(TextFormField).at(3), '3.8');
    await tap(t, 'Save Pet');
    expect(find.text('Care for Bruno'), findsOneWidget);
    expect(db.rows.values.single['species'], 'Dog');
    expect(db.rows.values.single['weight'], 3.8);
  });
  testWidgets('S1-11 / photo and edits stay on one profile', (t) async {
    final db = pets();
    final other = {...db.rows['b']!};
    await start(t, db);
    await tap(t, 'Edit Pet');
    final button = t.widget<TextButton>(
      find.widgetWithText(TextButton, 'Add photo (optional)'),
    );
    await t.runAsync(() async {
      button.onPressed!();
    });
    for (
      var i = 0;
      i < 25 && find.text('Change photo').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
    expect(find.text('Change photo'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'Leo');
    await tap(t, 'Save Pet');
    expect(db.rows['a']!['name'], 'Leo');
    expect(db.rows['a']!['photo'], startsWith('a/'));
    expect(db.rows['b'], equals(other));
  });
  testWidgets('S1-11 / cancel discards edits', (t) async {
    final db = pets();
    await start(t, db);
    await tap(t, 'Edit Pet');
    await t.enterText(find.byType(TextFormField).first, 'Leo');
    await tap(t, 'Cancel');
    expect(db.rows['a']!['name'], 'Milo');
  });
  testWidgets(
    'S1-12 and S1-13 / selected pet drives food and schedule handoff',
    (t) async {
      String? handoff;
      await start(t, pets(), schedule: (_, id) => handoff = id);
      await tap(t, 'Feeding Guide');
      expect(find.text('Complete cat food'), findsOneWidget);
      await back(t);
      await tap(t, 'Switch Pet');
      await tap(t, 'Bruno');
      expect(find.text('Care for Bruno'), findsOneWidget);
      await tap(t, 'Feeding Guide');
      expect(find.text('Complete dog food'), findsOneWidget);
      expect(find.text('Complete cat food'), findsNothing);
      expect(find.text('Foods to Avoid'), findsOneWidget);
      await back(t);
      await tap(t, 'Vaccination Schedule');
      expect(handoff, 'b');
    },
  );
  testWidgets('S1-24 / pets with identical names keep separate IDs', (t) async {
    final db = pets();
    db.rows['b']!['name'] = 'Milo';
    String? selected;
    await start(t, db, schedule: (_, id) => selected = id);
    await tap(t, 'Switch Pet');
    await tap(t, 'Select');
    await tap(t, 'Vaccination Schedule');
    expect(selected, 'b');
  });
}
