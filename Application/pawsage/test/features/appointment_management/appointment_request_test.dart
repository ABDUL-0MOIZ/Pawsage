import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/features/appointment_management/domain/entities/appointment_request.dart';

void main() {
  group('AppointmentRequest.fromJson', () {
    test('maps an accepted appointment with its scheduled date', () {
      final request = AppointmentRequest.fromJson({
        'id': 'request-1',
        'owner_id': 'owner-1',
        'vet_id': 'vet-1',
        'pet_id': 'pet-1',
        'reason': 'Routine check-up',
        'status': 'accepted',
        'created_at': '2026-12-20T09:00:00.000Z',
        'appointment_at': '2027-01-05T10:30:00.000Z',
      });

      expect(request.id, 'request-1');
      expect(request.ownerId, 'owner-1');
      expect(request.vetId, 'vet-1');
      expect(request.petId, 'pet-1');
      expect(request.reason, 'Routine check-up');
      expect(request.status, 'accepted');
      expect(request.createdAt, DateTime.parse('2026-12-20T09:00:00.000Z'));
      expect(request.appointmentAt, DateTime.parse('2027-01-05T10:30:00.000Z'));
    });

    test('supports pending requests without an appointment time', () {
      final request = AppointmentRequest.fromJson({
        'id': 'request-2',
        'owner_id': 'owner-1',
        'vet_id': 'vet-2',
        'pet_id': 'pet-3',
        'reason': 'Vaccination consultation',
        'status': 'pending',
        'created_at': '2026-12-21T12:00:00.000Z',
        'appointment_at': null,
      });

      expect(request.status, 'pending');
      expect(request.appointmentAt, isNull);
    });
  });
}
