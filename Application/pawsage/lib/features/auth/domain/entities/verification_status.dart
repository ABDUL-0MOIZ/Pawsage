enum VerificationStatus {
  pending,
  approved,
  rejected;

  static VerificationStatus fromString(String? value) =>
      VerificationStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => VerificationStatus.pending,
      );
}
