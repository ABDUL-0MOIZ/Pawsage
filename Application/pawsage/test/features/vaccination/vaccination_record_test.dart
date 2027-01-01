import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/vaccination/domain/entities/vaccination_record.dart';

void main() {
  group('VaccinationRecord.fromMap', () {
    test('maps vaccination, pet, evidence and due-date fields', () {
      final record = VaccinationRecord.fromMap({
        'id': 'record-1',
        'pet_id': 'pet-1',
        'vaccine_name': 'Rabies',
        'dose_date': '2026-12-01',
        'next_due_date': '2027-12-01',
        'record_source': 'manual',
        'is_owner_reported': true,
        'source_image_path': 'owner-1/pet-1/card.jpg',
        'pet': {'name': 'Buddy'},
      });

      expect(record.id, 'record-1');
      expect(record.petId, 'pet-1');
      expect(record.petName, 'Buddy');
      expect(record.vaccineName, 'Rabies');
      expect(record.doseDate, DateTime(2026, 12, 1));
      expect(record.nextDueDate, DateTime(2027, 12, 1));
      expect(record.sourceImagePath, 'owner-1/pet-1/card.jpg');
      expect(record.isOwnerReported, isTrue);
    });

    test('allows a missing next due date and evidence path', () {
      final record = VaccinationRecord.fromMap({
        'id': 'record-2',
        'pet_id': 'pet-2',
        'vaccine_name': 'DHPP',
        'dose_date': '2026-11-15',
        'next_due_date': null,
      });

      expect(record.nextDueDate, isNull);
      expect(record.sourceImagePath, isNull);
      expect(record.petName, 'Pet');
      expect(record.isOwnerReported, isTrue);
    });
  });

  group('VaccinationRecord due status', () {
    test('marks a past next due date as overdue', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final record = VaccinationRecord(
        id: 'record-3',
        petId: 'pet-1',
        petName: 'Buddy',
        vaccineName: 'Rabies',
        doseDate: DateTime(2026, 1, 1),
        nextDueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
        isOwnerReported: true,
      );

      expect(record.isOverdue, isTrue);
      expect(record.isDueToday, isFalse);
    });

    test('marks a due date with no time component as due today', () {
      final today = DateTime.now();
      final record = VaccinationRecord(
        id: 'record-4',
        petId: 'pet-1',
        petName: 'Buddy',
        vaccineName: 'Rabies',
        doseDate: DateTime(2026, 1, 1),
        nextDueDate: DateTime(today.year, today.month, today.day),
        isOwnerReported: true,
      );

      expect(record.isDueToday, isTrue);
      expect(record.isOverdue, isFalse);
    });

    test('does not mark a record without a due date as overdue or due today', () {
      final record = VaccinationRecord(
        id: 'record-5',
        petId: 'pet-1',
        petName: 'Buddy',
        vaccineName: 'DHPP',
        doseDate: DateTime(2026, 1, 1),
        isOwnerReported: true,
      );

      expect(record.isOverdue, isFalse);
      expect(record.isDueToday, isFalse);
    });
  });
}
