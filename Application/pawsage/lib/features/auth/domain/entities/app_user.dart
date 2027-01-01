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
    this.vetReviewNote,
    this.vetReviewedAt,
    this.hasVetApplication = false,
    this.accountStatus = 'active',
  });

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final UserRole role;
  final VerificationStatus? vetStatus;
  final String? vetReviewNote;
  final DateTime? vetReviewedAt;
  final bool hasVetApplication;
  final String accountStatus;

  bool get isRestricted => accountStatus == 'restricted';
  bool get isApprovedVet =>
      role == UserRole.vet && vetStatus == VerificationStatus.approved;
}
