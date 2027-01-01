import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/preview_husnain.dart' show PreviewStore;

import 'husnain_pet_test.dart' show start, tap;

void main() {
  for (final row in [
    ['blank name', '   ', 'Mixed', '2', '4'],
    ['blank breed', 'Milo', '  ', '2', '4'],
    ['long name', 'x' * 81, 'Mixed', '2', '4'],
    ['negative age', 'Milo', 'Mixed', '-1', '4'],
    ['nonfinite age', 'Milo', 'Mixed', 'NaN', '4'],
    ['infinite weight', 'Milo', 'Mixed', '2', 'Infinity'],
    ['zero weight', 'Milo', 'Mixed', '2', '0'],
    ['text weight', 'Milo', 'Mixed', '2', 'abc'],
  ]) {
    testWidgets('Pet form rejects ${row.first}', (t) async {
      final db = PreviewStore();
      await start(t, db);
      await tap(t, 'Add Pet');
      for (final (i, value) in row.skip(1).indexed) {
        await t.enterText(find.byType(TextFormField).at(i), value);
      }
      await tap(t, 'Save Pet');
      expect(db.rows, isEmpty);
      expect(find.byType(Form), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
