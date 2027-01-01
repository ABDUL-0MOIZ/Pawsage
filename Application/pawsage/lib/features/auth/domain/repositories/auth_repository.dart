import 'dart:typed_data';

import '../entities/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> watchCurrentUser();

  Stream<void> get passwordRecoveryRequests;

  Future<AppUser?> getCurrentUser();

  Future<void> signUpOwner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  });

  Future<String> createVetAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  });

  Future<bool> isVetLicenseAvailable(String licenseNumber);

  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String licenseNumber,
    required String licenseAuthority,
    required String graduationYear,
    required List<String> documentPaths,
  });

  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    required String docType,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String newPassword);
}
