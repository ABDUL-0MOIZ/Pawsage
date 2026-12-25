import '../entities/appointment_request.dart';

abstract interface class AppointmentRepository {
  Future<List<AppointmentRequest>> getRequests({
    required String userId,
    required bool isVet,
  });

  Future<List<DateTime>> getSlots(String vetId, {bool includeBooked = false});

  Future<void> setAvailability(DateTime startsAt, {required bool add});

  Future<void> updateRequest(
    String requestId,
    String status, {
    DateTime? appointmentAt,
  });
}
