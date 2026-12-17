import 'dart:typed_data';

import '../entities/app_user.dart';

/// UI sirf is abstract class se baat karti hai, Supabase se nahi.
abstract class AuthRepository {
  /// Login/logout par naya value deta hai. null = signed out.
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
  });

  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String graduationYear,
    required String licenseNumber,
    required String licenseAuthority,
    required List<String> documentPaths,
  });

  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String newPassword);
}
