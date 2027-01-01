import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/vaccination/domain/entities/vaccination_record.dart';
import 'package:pawsage/features/vaccination/domain/services/vaccination_duplicate_checker.dart';

VaccinationRecord _record({
  String id = 'record-1',
  String petId = 'pet-1',
  String vaccineName = 'Rabies',
  DateTime? doseDate,
}) {
  return VaccinationRecord(
    id: id,
    petId: petId,
    petName: 'Buddy',
    vaccineName: vaccineName,
    doseDate: doseDate ?? DateTime(2026, 12, 10),
    isOwnerReported: true,
  );
}

void main() {
  group('VaccinationDuplicateChecker', () {
    test('matches same pet, vaccine and dose date', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: [_record()],
          petId: 'pet-1',
          vaccineName: 'Rabies',
          doseDate: DateTime(2026, 12, 10),
        ),
        isTrue,
      );
    });

    test('ignores vaccine name casing and extra whitespace', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: [_record(vaccineName: '  Rabies  Vaccine ')],
          petId: 'pet-1',
          vaccineName: 'rabies   vaccine',
          doseDate: DateTime(2026, 12, 10),
        ),
        isTrue,
      );
    });

    test('does not match a different pet', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: [_record()],
          petId: 'pet-2',
          vaccineName: 'Rabies',
          doseDate: DateTime(2026, 12, 10),
        ),
        isFalse,
      );
    });

    test('does not match a different dose date', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: [_record()],
          petId: 'pet-1',
          vaccineName: 'Rabies',
          doseDate: DateTime(2026, 12, 11),
        ),
        isFalse,
      );
    });

    test('does not match a different vaccine', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: [_record()],
          petId: 'pet-1',
          vaccineName: 'DHPP',
          doseDate: DateTime(2026, 12, 10),
        ),
        isFalse,
      );
    });

    test('returns false when there are no existing records', () {
      expect(
        VaccinationDuplicateChecker.isDuplicate(
          existingRecords: const [],
          petId: 'pet-1',
          vaccineName: 'Rabies',
          doseDate: DateTime(2026, 12, 10),
        ),
        isFalse,
      );
    });
  });
}
