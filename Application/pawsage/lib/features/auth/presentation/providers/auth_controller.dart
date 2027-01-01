import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/auth_repository.dart';
import 'auth_providers.dart';

/// Button ki loading/error state yahan se aati hai.
/// Success par navigation router khud kar deta hai (session milte hi).
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> signIn({required String email, required String password}) {
    return _run(() => _repo.signIn(email: email, password: password));
  }

  Future<void> signUpOwner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(
      () => _repo.signUpOwner(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      ),
    );
  }

  Future<String> createVetAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  }) => _repo.createVetAccount(
    fullName: fullName,
    email: email,
    phone: phone,
    password: password,
    licenseNumber: licenseNumber,
  );

  Future<bool> isVetLicenseAvailable(String licenseNumber) =>
      _repo.isVetLicenseAvailable(licenseNumber);

  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String graduationYear,
    required String licenseNumber,
    required String licenseAuthority,
    required List<String> documentPaths,
  }) => _repo.submitVetApplication(
    clinicName: clinicName,
    degree: degree,
    university: university,
    graduationYear: graduationYear,
    licenseNumber: licenseNumber,
    licenseAuthority: licenseAuthority,
    documentPaths: documentPaths,
  );

  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    required String docType,
  }) => _repo.uploadVetDocument(
    userId: userId,
    fileName: fileName,
    bytes: bytes,
    contentType: contentType,
    docType: docType,
  );
  Future<void> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));

  Future<void> updatePassword(String newPassword) =>
      _run(() => _repo.updatePassword(newPassword));
  Future<void> signOut() => _run(_repo.signOut);

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
