import '../../domain/entities/appointment_request.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../datasources/appointment_remote_data_source.dart';

class AppointmentRepositoryImpl implements AppointmentRepository {
  const AppointmentRepositoryImpl(this._remote);

  final AppointmentRemoteDataSource _remote;

  @override
  Future<List<AppointmentRequest>> getRequests({
    required String userId,
    required bool isVet,
  }) async {
    final rows = await _remote.getRequests(userId: userId, isVet: isVet);
    return rows.map(AppointmentRequest.fromJson).toList();
  }

  @override
  Future<List<DateTime>> getSlots(
    String vetId, {
    bool includeBooked = false,
  }) {
    return _remote.getSlots(vetId, includeBooked: includeBooked);
  }

  @override
  Future<void> setAvailability(DateTime startsAt, {required bool add}) {
    return _remote.setAvailability(startsAt, add: add);
  }

  @override
  Future<void> updateRequest(
    String requestId,
    String status, {
    DateTime? appointmentAt,
  }) {
    return _remote.updateRequest(
      requestId,
      status,
      appointmentAt: appointmentAt,
    );
  }
}
