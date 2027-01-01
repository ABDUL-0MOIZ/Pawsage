import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/core/utils/validators.dart';
import 'package:pawsage/features/vaccination/domain/entities/vaccination_record.dart';


void main() {
  group('Signup validation', () {
    for (final input in [
      '03001234567',
      '+923001234567',
      '3001234567',
      '0300-1234567',
    ]) {
      test('accepts $input', () => expect(Validators.phone(input), isNull));
    }
    for (final input in ['', '0300123456', '12345678901', '0300AB34567']) {
      test(
        'rejects phone [$input]',
        () => expect(Validators.phone(input), isNotNull),
      );
    }
    test(
      'accepts email with plus tag',
      () => expect(Validators.email('qa+vet@example.com'), isNull),
    );
    for (final input in ['  ', 'name@', 'name example.com']) {
      test(
        'rejects email [$input]',
        () => expect(Validators.email(input), isNotNull),
      );
    }
    test('password confirmation must match', () {
      final validate = Validators.confirmPassword(() => 'Dummy1!x');
      expect(validate('Dummy1!x'), isNull);
      expect(validate('Dummy1!y'), isNotNull);
    });
  });
  for (final offset in <int?>[null, -1, 0, 1]) {
    test('Vaccine due date offset $offset', () {
      final now = DateTime.now();
      final record = VaccinationRecord(
        id: 'a',
        petId: 'cat',
        petName: 'Milo',
        vaccineName: 'Test',
        doseDate: DateTime(2020),
        isOwnerReported: true,
        nextDueDate: offset == null
            ? null
            : DateTime(now.year, now.month, now.day + offset, 15),
      );
      expect(record.isDueToday, offset == 0);
      expect(record.isOverdue, offset == -1);
    });
  }
}
