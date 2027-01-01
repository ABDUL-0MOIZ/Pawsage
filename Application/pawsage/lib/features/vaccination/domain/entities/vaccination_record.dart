/// A saved vaccination entry with the pet name needed by the owner schedule.
class VaccinationRecord {
  const VaccinationRecord({
    required this.id,
    required this.petId,
    required this.petName,
    required this.vaccineName,
    required this.doseDate,
    required this.isOwnerReported,
    this.nextDueDate,
    this.veterinarianName,
    this.clinicName,
    this.notes,
    this.recordSource = 'manual',
    this.sourceImagePath,
  });

  final String id;
  final String petId;
  final String petName;
  final String vaccineName;
  final DateTime doseDate;
  final DateTime? nextDueDate;
  final String? veterinarianName;
  final String? clinicName;
  final String? notes;
  final String recordSource;
  final bool isOwnerReported;
  final String? sourceImagePath;

  bool get isOverdue {
    final due = nextDueDate;
    if (due == null) return false;
    final today = DateTime.now();
    final dueDay = DateTime(due.year, due.month, due.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    return dueDay.isBefore(todayDay);
  }

  bool get isDueToday {
    final due = nextDueDate;
    if (due == null) return false;
    final today = DateTime.now();
    return due.year == today.year &&
        due.month == today.month &&
        due.day == today.day;
  }

  factory VaccinationRecord.fromMap(Map<String, dynamic> map) {
    final pet = map['pet'] as Map<String, dynamic>? ??
        map['pets'] as Map<String, dynamic>? ??
        const <String, dynamic>{};

    return VaccinationRecord(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      petName: pet['name'] as String? ?? 'Pet',
      vaccineName: map['vaccine_name'] as String? ?? 'Vaccine',
      doseDate: DateTime.parse(map['dose_date'] as String),
      nextDueDate: map['next_due_date'] == null
          ? null
          : DateTime.parse(map['next_due_date'] as String),
      veterinarianName: map['veterinarian_name'] as String?,
      clinicName: map['clinic_name'] as String?,
      notes: map['notes'] as String?,
      recordSource: map['record_source'] as String? ?? 'manual',
      isOwnerReported: map['is_owner_reported'] as bool? ?? true,
      sourceImagePath: map['source_image_path'] as String?,
    );
  }
}
