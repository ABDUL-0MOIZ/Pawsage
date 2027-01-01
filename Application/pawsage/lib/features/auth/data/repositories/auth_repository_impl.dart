import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  // Converts errors into AppException.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      debugPrint('AuthRepository error: $e');
      throw AppException.from(e);
    }
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield await _safeCurrentUser();

    await for (final state in _remote.authChanges) {
      if (state.event == AuthChangeEvent.tokenRefreshed) {
        continue;
      }

      yield await _safeCurrentUser();
    }
  }

  Future<AppUser?> _safeCurrentUser() async {
    try {
      return await getCurrentUser();
    } catch (e) {
      debugPrint('Profile fetch failed: $e');
      return null;
    }
  }

  @override
  Future<AppUser?> getCurrentUser() => _guard(() async {
    final session = _remote.currentSession;

    if (session == null) return null;

    final map = await _remote
        .fetchProfile(session.user.id)
        .timeout(const Duration(seconds: 10));

    if (map == null) return null;

    return UserModel.fromMap(map);
  });

  @override
  Future<void> signUpOwner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) => _guard(
    () => _remote.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      fullName: fullName.trim(),
      phone: phone.trim(),
    ),
  );

  @override
  Future<String> createVetAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  }) => _guard(
    () => _remote.createVetAccount(
      email: email.trim().toLowerCase(),
      password: password,
      licenseNumber: licenseNumber.trim(),
      fullName: fullName.trim(),
      phone: phone.trim(),
    ),
  );

  @override
  Future<bool> isVetLicenseAvailable(String licenseNumber) =>
      _guard(() => _remote.isVetLicenseAvailable(licenseNumber.trim()));

  @override
  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String graduationYear,
    required String licenseNumber,
    required String licenseAuthority,
    required List<String> documentPaths,
  }) {
    return _guard(
      () => _remote.submitVetApplication(
        clinicName: clinicName.trim(),
        degree: degree.trim(),
        university: university.trim(),
        graduationYear: graduationYear.trim(),
        licenseNumber: licenseNumber.trim(),
        licenseAuthority: licenseAuthority.trim(),
        documentPaths: documentPaths,
      ),
    );
  }

  @override
  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    required String docType,
  }) => _guard(
    () => _remote.uploadVetDocument(
      userId: userId,
      fileName: fileName,
      bytes: bytes,
      contentType: contentType,
      docType: docType,
    ),
  );

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _remote.signIn(
          email: email.trim().toLowerCase(),
          password: password,
        ),
      );

  @override
  Stream<void> get passwordRecoveryRequests => _remote.authChanges
      .where((state) => state.event == AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Future<void> signOut() => _guard(_remote.signOut);

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _remote.sendPasswordReset(email.trim().toLowerCase()));

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _remote.updatePassword(newPassword));
}
