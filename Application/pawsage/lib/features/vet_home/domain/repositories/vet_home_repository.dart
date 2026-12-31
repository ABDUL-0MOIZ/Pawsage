import '../entities/vet_dashboard.dart';

abstract class VetHomeRepository {
  Future<VetDashboard> fetchDashboard();

  Future<void> respond(String appointmentId, {required bool accept});
}
