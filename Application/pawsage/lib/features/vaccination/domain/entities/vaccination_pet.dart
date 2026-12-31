/// Pet details required by the manual vaccination flow.
class VaccinationPet {
  const VaccinationPet({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String? imageUrl;

  factory VaccinationPet.fromMap(Map<String, dynamic> map) {
    final species = (map['species'] as String? ?? 'Pet').trim();
    final breed = (map['breed'] as String?)?.trim();
    final dateOfBirth = map['date_of_birth'] == null
        ? null
        : DateTime.tryParse(map['date_of_birth'].toString());

    final age = map['age'];
    final details = <String>[
      if (species.isNotEmpty)
        '${species[0].toUpperCase()}${species.substring(1)}',
      if (breed != null && breed.isNotEmpty) breed,
      if (dateOfBirth != null) _formatAge(dateOfBirth)
      else if (age is num) '${age.toString().replaceFirst(RegExp(r'\.0
    ].join(' · ');

    return VaccinationPet(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Unnamed pet',
      description: details,
      imageUrl: map['image_url'] as String?,
    );
  }

  static String _formatAge(DateTime dateOfBirth) {
    final today = DateTime.now();
    var years = today.year - dateOfBirth.year;
    var months = today.month - dateOfBirth.month;
    if (today.day < dateOfBirth.day) months--;
    if (months < 0) {
      years--;
      months += 12;
    }

    if (years > 0) return '$years ${years == 1 ? 'year' : 'years'}';
    if (months > 0) return '$months ${months == 1 ? 'month' : 'months'}';
    return 'Under 1 month';
  }
}
), '')} ${age == 1 ? 'year' : 'years'}',
    ].join(' · ');

    return VaccinationPet(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Unnamed pet',
      description: details,
      imageUrl: map['image_url'] as String?,
    );
  }

  static String _formatAge(DateTime dateOfBirth) {
    final today = DateTime.now();
    var years = today.year - dateOfBirth.year;
    var months = today.month - dateOfBirth.month;
    if (today.day < dateOfBirth.day) months--;
    if (months < 0) {
      years--;
      months += 12;
    }

    if (years > 0) return '$years ${years == 1 ? 'year' : 'years'}';
    if (months > 0) return '$months ${months == 1 ? 'month' : 'months'}';
    return 'Under 1 month';
  }
}
