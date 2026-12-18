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
    final species = (map['species'] as String? ?? 'Pet');
    final breed = (map['breed'] as String?)?.trim();
    final details = [
      species[0].toUpperCase() + species.substring(1),
      if (breed != null && breed.isNotEmpty) breed,
    ].join(' · ');

    return VaccinationPet(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Unnamed pet',
      description: details,
      imageUrl: map['image_url'] as String?,
    );
  }
}
