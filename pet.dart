/// One pet that belongs to the signed-in owner.
class Pet {
  const Pet({
    required this.id,
    required this.name,
    required this.species,
    this.breed,
  });

  final String id;
  final String name;

  /// 'dog', 'cat' or 'other'
  final String species;
  final String? breed;

  factory Pet.fromMap(Map<String, dynamic> map) => Pet(
        id: map['id'] as String,
        name: map['name'] as String,
        species: map['species'] as String,
        breed: map['breed'] as String?,
      );

  /// Text under the name in the list, like "Dog · Labrador".
  String get subtitle {
    final kind = species[0].toUpperCase() + species.substring(1);
    final breedText = breed?.trim() ?? '';
    return breedText.isEmpty ? kind : '$kind · $breedText';
  }
}
