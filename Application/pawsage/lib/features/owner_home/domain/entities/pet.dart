enum PetSpecies {
  dog,
  cat;

  String get label => this == PetSpecies.dog ? 'Dog' : 'Cat';
}

enum VaccineState { overdue, dueSoon, upcoming, notRecorded }

class VaccineDue {
  const VaccineDue({required this.name, this.dueDate, this.lastGiven});

  final String name;
  final DateTime? dueDate;
  final DateTime? lastGiven;

  /// Din ginte waqt time ka farq nahi, sirf tareekh dekhte hain.
  int? daysUntilDue(DateTime now) {
    final due = dueDate;
    if (due == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(due.year, due.month, due.day).difference(today).inDays;
  }

  VaccineState stateAt(DateTime now) {
    final days = daysUntilDue(now);
    if (days == null) return VaccineState.notRecorded;
    if (days < 0) return VaccineState.overdue;
    if (days <= 14) return VaccineState.dueSoon;
    return VaccineState.upcoming;
  }
}

class Pet {
  const Pet({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.ageText,
    required this.weightKg,
    this.photoUrl,
    this.nextVaccine,
  });

  final String id;
  final String name;
  final PetSpecies species;
  final String breed;
  final String ageText;
  final double weightKg;
  final String? photoUrl;
  final VaccineDue? nextVaccine;

  String get weightText =>
      '${weightKg.toStringAsFixed(weightKg % 1 == 0 ? 0 : 1)} kg';

  /// Loading ke waqt skeleton ki shakal ke liye dummy data.
  static List<Pet> placeholders() => [
        Pet(
          id: 'loading-1',
          name: 'Loading',
          species: PetSpecies.dog,
          breed: 'Golden Retriever',
          ageText: '3 years',
          weightKg: 24,
          nextVaccine: VaccineDue(
            name: 'Rabies booster',
            dueDate: DateTime.now().add(const Duration(days: 20)),
          ),
        ),
        const Pet(
          id: 'loading-2',
          name: 'Loading',
          species: PetSpecies.cat,
          breed: 'Persian',
          ageText: '2 years',
          weightKg: 4,
        ),
      ];
}
