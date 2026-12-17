/// Minimal pet details required by the manual vaccination form.
/// The owner-pets feature can pass this object when navigating to the form.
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
}
