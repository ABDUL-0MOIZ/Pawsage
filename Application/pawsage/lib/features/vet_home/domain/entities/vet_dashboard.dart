import 'appointment.dart';

class VetDashboard {
  const VetDashboard({
    required this.requests,
    required this.schedule,
    required this.completed,
    required this.prescriptions,
  });

  final List<Appointment> requests;
  final List<Appointment> schedule;
  final int completed;
  final int prescriptions;

  int get appointmentsToday => schedule.length;
  int get pending => requests.length;

  /// Accept par request schedule mein chali jati hai, reject par hat jati hai.
  VetDashboard afterResponse(Appointment appointment, {required bool accept}) {
    final newRequests =
        requests.where((r) => r.id != appointment.id).toList();
    final newSchedule = accept
        ? ([
            ...schedule,
            appointment.copyWith(status: AppointmentStatus.confirmed),
          ]..sort((a, b) => a.time.compareTo(b.time)))
        : schedule;

    return VetDashboard(
      requests: newRequests,
      schedule: newSchedule,
      completed: completed,
      prescriptions: prescriptions,
    );
  }

  /// Loading ke waqt skeleton ki shakal banane ke liye dummy data.
  static VetDashboard placeholder() {
    final now = DateTime.now();
    Appointment item(String id, AppointmentStatus s) => Appointment(
          id: id,
          petName: 'Loading pet',
          breed: 'Breed name',
          ageText: '3 yrs',
          ownerName: 'Owner name',
          time: now,
          status: s,
        );

    return VetDashboard(
      requests: [
        item('r1', AppointmentStatus.pending),
        item('r2', AppointmentStatus.pending),
      ],
      schedule: [
        item('s1', AppointmentStatus.confirmed),
        item('s2', AppointmentStatus.confirmed),
        item('s3', AppointmentStatus.confirmed),
      ],
      completed: 0,
      prescriptions: 0,
    );
  }
}
