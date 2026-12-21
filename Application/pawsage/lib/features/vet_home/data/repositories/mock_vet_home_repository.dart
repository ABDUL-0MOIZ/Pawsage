import '../../domain/entities/appointment.dart';
import '../../domain/entities/vet_dashboard.dart';
import '../../domain/repositories/vet_home_repository.dart';

/// DEMO data (memory mein). Supabase ki appointments table ban jaye to
/// is ki jagah asli repository likhni hai, UI mein kuch nahi badlega.
class MockVetHomeRepository implements VetHomeRepository {
  static DateTime _today(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  final List<Appointment> _requests = [
    Appointment(
      id: 'req-1',
      petName: 'Bruno',
      breed: 'Golden Retriever',
      ageText: '3 yrs',
      ownerName: 'Ali Raza',
      time: _today(10, 30),
    ),
    Appointment(
      id: 'req-2',
      petName: 'Mittens',
      breed: 'Persian Cat',
      ageText: '2 yrs',
      ownerName: 'Sana Fatima',
      time: _today(11, 15),
    ),
    Appointment(
      id: 'req-3',
      petName: 'Rocky',
      breed: 'German Shepherd',
      ageText: '4 yrs',
      ownerName: 'Usman Saleem',
      time: _today(14, 0),
    ),
  ];

  final List<Appointment> _schedule = [
    Appointment(
      id: 'sch-1',
      petName: 'Max',
      breed: 'Labrador',
      ageText: '5 yrs',
      ownerName: 'Hira Malik',
      time: _today(9, 0),
      status: AppointmentStatus.confirmed,
    ),
    Appointment(
      id: 'sch-2',
      petName: 'Lucy',
      breed: 'Beagle',
      ageText: '3 yrs',
      ownerName: 'Bilal Ahmed',
      time: _today(12, 0),
      status: AppointmentStatus.confirmed,
    ),
    Appointment(
      id: 'sch-3',
      petName: 'Coco',
      breed: 'Shih Tzu',
      ageText: '4 yrs',
      ownerName: 'Maria Khan',
      time: _today(15, 0),
      status: AppointmentStatus.confirmed,
    ),
  ];

  @override
  Future<VetDashboard> fetchDashboard() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return VetDashboard(
      requests: List.of(_requests),
      schedule: List.of(_schedule),
      completed: 12,
      prescriptions: 18,
    );
  }

  @override
  Future<void> respond(String appointmentId, {required bool accept}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final index = _requests.indexWhere((r) => r.id == appointmentId);
    if (index < 0) return;
    final request = _requests.removeAt(index);
    if (accept) {
      _schedule
        ..add(request.copyWith(status: AppointmentStatus.confirmed))
        ..sort((a, b) => a.time.compareTo(b.time));
    }
  }
}
