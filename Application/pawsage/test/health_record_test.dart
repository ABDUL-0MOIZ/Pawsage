import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/health_records/domain/health_record.dart';

HealthRecord entry(String id, String day, String saved, {bool vaccine = false}) {
  return HealthRecord(
    id: id, petId: 'test-pet', type: vaccine ? RecordType.dose : RecordType.visit,
    date: DateTime.parse(day), createdAt: DateTime.parse(saved),
    title: 'Test entry', details: '', source: RecordSource.owner,
    isVaccination: vaccine, entryMethod: vaccine ? 'Manual entry' : null,
  );
}

void main() {
  test('S1-27: reopening tied entries preserves order and source', () {
    HealthRecord row(String id, String source) => HealthRecord.fromMap({
      'id': id, 'pet_id': 'pet-a', 'record_type': 'visit',
      'record_date': '2026-12-20', 'created_at': '2026-12-21T10:00:00Z',
      'title': 'Checkup', 'source': source,
    });
    for (final rows in [
      [row('b', 'owner'), row('a', 'vet')],
      [row('a', 'vet'), row('b', 'owner')],
    ]) {
      final result = sortHealthRecords(rows);
      expect(result.map((r) => r.id), ['a', 'b']);
      expect(result.map((r) => r.source), [RecordSource.vet, RecordSource.owner]);
    }
  });
  test('Timeline orders date first and latest saved record second', () {
    final visit = entry('visit', '2026-12-21', '2026-12-21T10:00:00Z');
    final dose = entry('dose', '2026-12-21', '2026-12-21T12:00:00Z', vaccine: true);
    final older = entry('older', '2026-12-20', '2026-12-21T14:00:00Z');
    final sorted = sortHealthRecords([older, visit, dose]);
    expect(sorted.map((r) => r.id).toList(), ['dose', 'visit', 'older']);
    expect(sorted.first.isVaccination, true);
    expect(sorted.first.source.label, 'Owner');
  });
  test('Model reads the date and source from a database row', () {
    final r = HealthRecord.fromMap({
      'id': '1', 'pet_id': 'test-pet', 'record_type': 'treatment',
      'record_date': '2026-12-20', 'created_at': '2026-12-21T10:00:00Z',
      'title': 'Test treatment', 'details': 'Fictional test', 'source': 'owner',
    });
    expect(r.type, RecordType.treatment);
    expect(r.date, DateTime(2026, 12, 20));
    expect(r.source, RecordSource.owner);
  });
}
