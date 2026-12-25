class AppointmentRequest {
  const AppointmentRequest({
    required this.id,
    required this.ownerId,
    required this.vetId,
    required this.petId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.appointmentAt,
  });

  final String id;
  final String ownerId;
  final String vetId;
  final String petId;
  final String reason;
  final String status;
  final DateTime createdAt;
  final DateTime? appointmentAt;

  factory AppointmentRequest.fromJson(Map<String, dynamic> json) {
    return AppointmentRequest(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      vetId: json['vet_id'] as String,
      petId: json['pet_id'] as String,
      reason: json['reason'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      appointmentAt: json['appointment_at'] == null
          ? null
          : DateTime.parse(json['appointment_at'] as String),
    );
  }
}
