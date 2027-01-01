import '../entities/vaccination_record.dart';

/// Matches duplicate doses for the same pet, vaccine and calendar date.
class VaccinationDuplicateChecker {
  const VaccinationDuplicateChecker._();

  static bool isDuplicate({
    required Iterable<VaccinationRecord> existingRecords,
    required String petId,
    required String vaccineName,
    required DateTime doseDate,
  }) {
    final normalizedName = _normalize(vaccineName);
    if (normalizedName.isEmpty) return false;

    return existingRecords.any((record) =>
        record.petId == petId &&
        _normalize(record.vaccineName) == normalizedName &&
        _sameCalendarDay(record.doseDate, doseDate));
  }

  static String _normalize(String value) =>
      value.trim().replaceAll(RegExp(r'\\s+'), ' ').toLowerCase();

  static bool _sameCalendarDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
