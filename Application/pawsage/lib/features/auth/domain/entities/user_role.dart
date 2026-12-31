enum UserRole {
  owner,
  vet,
  admin;

  /// DB ki string ('owner' / 'vet' / 'admin') se enum.
  static UserRole fromString(String? value) => UserRole.values.firstWhere(
        (r) => r.name == value,
        orElse: () => UserRole.owner,
      );
}
