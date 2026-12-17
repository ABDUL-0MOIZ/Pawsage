import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/env.dart';
import '../../../../core/constants/db_tabels.dart';

/// Sirf Supabase calls. Koi business logic nahi.
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;

  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  /// `data` ko backend ka trigger parh kar profiles row banata hai.
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final result = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'phone': phone},
    );
    if (result.session == null) {
      throw const AuthException(
        'Account created. Verify your email, then sign in to continue.',
      );
    }
  }

  Future<String> createVetAccount({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final existingUser = _client.auth.currentUser;
    if (existingUser != null) return existingUser.id;

    final result = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'phone': phone, 'requested_role': 'vet','role': 'vet'},
    );
    final user = result.user;
    if (user == null) {
      throw const AuthException(
        'Unable to create your account. Please try again.',
      );
    }
    if (result.session == null) {
      throw const AuthException(
        'Email confirmation is enabled. Verify your email and sign in to finish your application.',
      );
    }

    // Signup ke baad RLS sirf authenticated self ke pending vet profile ko allow karti hai.
    return user.id;
  }

  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String graduationYear,
    required String licenseNumber,
    required String licenseAuthority,
    required List<String> documentPaths,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to submit your application.');
    }
    await _client.from(DbTables.vetProfiles).insert({
      'id': user.id,
      'clinic_name': clinicName,
      'degree': degree,
      'university': university,
      'graduation_year': int.parse(graduationYear),
      'license_number': licenseNumber,
      'license_authority': licenseAuthority,
      'verification_status': 'pending',
      'document_paths': documentPaths,
    });
  }

  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    await _client.storage
        .from(DbTables.vetDocuments)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> sendPasswordReset(String email) async => _client.auth
      .resetPasswordForEmail(email, redirectTo: Env.passwordResetRedirect);
  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<Map<String, dynamic>?> fetchProfile(String userId) {
    return _client
        .from(DbTables.profiles)
        .select('*')
        .eq('id', userId)
        .maybeSingle();
  }

}

