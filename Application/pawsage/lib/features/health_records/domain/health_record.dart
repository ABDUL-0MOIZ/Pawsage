import 'package:flutter/material.dart';

/// What kind of entry it is. The text is what the user sees.
enum RecordType {
  visit('Visit', Icons.local_hospital_outlined),
  treatment('Treatment', Icons.healing_outlined),
  dose('Dose', Icons.vaccines_outlined);

  const RecordType(this.label, this.icon);

  final String label;
  final IconData icon;

  static RecordType fromString(String? value) => RecordType.values.firstWhere(
        (t) => t.name == value,
        orElse: () => RecordType.visit,
      );
}

/// Who the information came from.
/// For now every entry is added by the owner. 'vet' is for a later sprint.
enum RecordSource {
  owner('Owner'),
  vet('Vet');

  const RecordSource(this.label);

  final String label;

  static RecordSource fromString(String? value) =>
      RecordSource.values.firstWhere(
        (s) => s.name == value,
        orElse: () => RecordSource.owner,
      );
}

/// One dated entry in a pet's health history.
class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.petId,
    required this.type,
    required this.date,
    required this.title,
    required this.details,
    required this.source,
    required this.createdAt,
    this.isVaccination = false,
    this.entryMethod,
  });

  final String id;
  final String petId;
  final RecordType type;
  final DateTime date;
  final String title;
  final String details;
  final RecordSource source;
  final DateTime createdAt;
  final bool isVaccination;
  final String? entryMethod;

  factory HealthRecord.fromMap(Map<String, dynamic> map) => HealthRecord(
        id: map['id'] as String,
        petId: map['pet_id'] as String,
        type: RecordType.fromString(map['record_type'] as String?),
        // "2026-12-20" becomes that exact day, with no time zone shift.
        date: DateTime.parse(map['record_date'] as String),
        title: map['title'] as String,
        details: (map['details'] as String?) ?? '',
        source: RecordSource.fromString(map['source'] as String?),
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

List<HealthRecord> sortHealthRecords(Iterable<HealthRecord> records) {
  return records.toList()..sort((a, b) {
    final dateOrder = b.date.compareTo(a.date);
    if (dateOrder != 0) return dateOrder;
    final createdOrder = b.createdAt.compareTo(a.createdAt);
    if (createdOrder != 0) return createdOrder;
    return a.id.compareTo(b.id);
  });
}

