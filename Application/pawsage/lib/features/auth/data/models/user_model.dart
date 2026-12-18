import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/entities/verification_status.dart';

class UserModel extends AppUser {
  const UserModel({
    required super.id,
    required super.email,
    required super.fullName,
    required super.role,
    super.phone,
    super.vetStatus,
    super.hasVetApplication,
  });

  /// `profiles` row, jis ke saath `vet_profiles(verification_status)` joined ho.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    final role = UserRole.fromString(map['role'] as String?);

    // One-to-one join kabhi object aata hai kabhi list, dono handle
    final vet = map['vet_profiles'];
    Map<String, dynamic>? vetMap;
    if (vet is List && vet.isNotEmpty) {
      vetMap = Map<String, dynamic>.from(vet.first as Map);
    } else if (vet is Map) {
      vetMap = Map<String, dynamic>.from(vet);
    }
    final hasVetApplication =
        role == UserRole.vet && vetMap != null;

    final vetStatus = vetMap == null
        ? null
        : VerificationStatus.fromString(
      vetMap['verification_status'] as String?,
    );
    return UserModel(
      id: map['id'] as String,
      email: (map['email'] as String?) ?? '',
      fullName: (map['full_name'] as String?) ?? '',
      phone: map['phone'] as String?,
      role: role,
      hasVetApplication: hasVetApplication,
      vetStatus: vetStatus,
    );
  }
}
