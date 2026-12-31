enum AppointmentStatus { pending, confirmed, completed }

class Appointment {
  const Appointment({
    required this.id,
    required this.petName,
    required this.breed,
    required this.ageText,
    required this.ownerName,
    required this.time,
    this.status = AppointmentStatus.pending,
    this.photoUrl,
  });

  final String id;
  final String petName;
  final String breed;
  final String ageText;
  final String ownerName;
  final DateTime time;
  final AppointmentStatus status;
  final String? photoUrl;

  Appointment copyWith({AppointmentStatus? status}) => Appointment(
        id: id,
        petName: petName,
        breed: breed,
        ageText: ageText,
        ownerName: ownerName,
        time: time,
        status: status ?? this.status,
        photoUrl: photoUrl,
      );
}
