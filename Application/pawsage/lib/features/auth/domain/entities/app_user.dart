
import 'user_role.dart';
import 'verification_status.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.vetStatus,
    this.hasVetApplication = false,
  });

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final UserRole role;

  // Sirf vet ke liye.
  final VerificationStatus? vetStatus;

  // True only when a vet application exists.
  final bool hasVetApplication;

  bool get isApprovedVet =>
      role == UserRole.vet &&
          vetStatus == VerificationStatus.approved;
}
