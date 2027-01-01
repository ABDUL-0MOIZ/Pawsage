import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/env.dart';
import '../../../../core/constants/db_tabels.dart';
import '../../../../core/errors/app_exception.dart';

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
      emailRedirectTo: Env.emailVerificationRedirect,
    );

    // Supabase returns an empty identities list for an existing email
    // when email confirmation is enabled. Do not treat that as a new signup.
    if (result.user?.identities?.isEmpty ?? false) {
      throw const AuthException(
        'An account already exists with this email. Please sign in instead.',
      );
    }

    // Email confirmation required: user will return through the app deep link.
  }

  Future<String> createVetAccount({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String licenseNumber,
  }) async {
    final existingUser = _client.auth.currentUser;
    if (existingUser != null) return existingUser.id;

    final AuthResponse result;
    try {
      result = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'requested_role': 'vet',
          'role': 'vet',
          'license_number': licenseNumber.trim(),
        },
        emailRedirectTo: Env.emailVerificationRedirect,
      );
    } catch (_) {
      // A concurrent signup may have claimed the number after the first check.
      if (!await isVetLicenseAvailable(licenseNumber)) {
        throw const AppException(
          'An account already uses this registration number. Check the number before continuing.',
          title: 'Duplicate registration number',
        );
      }
      rethrow;
    }
    final user = result.user;
    if (user == null) {
      throw const AuthException(
        'Unable to create your account. Please try again.',
      );
    }

    // Apply the same duplicate-email protection to veterinarian registration.
    if (user.identities?.isEmpty ?? false) {
      throw const AuthException(
        'An account already exists with this email. Please sign in instead.',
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

  Future<bool> isVetLicenseAvailable(String licenseNumber) async {
    final result = await _client.rpc(
      'is_vet_license_available',
      params: {'p_license_number': licenseNumber},
    );
    return result == true;
  }

  Future<void> submitVetApplication({
    required String clinicName,
    required String degree,
    required String university,
    required String licenseNumber,
    required String licenseAuthority,
    required String graduationYear,
    List<String>? documentPaths,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Your session expired. Please sign in again.');
    }

    final userId = user.id;

    final profile = await _client
        .from(DbTables.profiles)
        .select('role')
        .eq('id', userId)
        .single();

    if (profile['role'] != 'vet') {
      throw Exception('This account is not registered as a veterinarian.');
    }

    final existing = await _client
        .from('vet_profiles')
        .select('user_id')
        .eq('user_id', userId)
        .maybeSingle();

    final applicationData = {
      'user_id': userId,
      'degree_name': degree.trim(),
      'university': university.trim(),
      'license_number': licenseNumber.trim(),
      'license_authority': licenseAuthority.trim(),
      'clinic_name': clinicName.trim(),
      'graduation_year': int.tryParse(graduationYear.trim()),
    };

    if (existing == null) {
      await _client.from('vet_profiles').insert({
        ...applicationData,
        'verification_status': 'pending',
      });
    } else {
      // Existing application update: verification status ko touch nahi karna.
      await _client
          .from('vet_profiles')
          .update(applicationData)
          .eq('user_id', userId);
    }
  }

  Future<String> uploadVetDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    required String docType,
  }) async {
    final currentUser = _client.auth.currentUser;

    if (currentUser == null || currentUser.id != userId) {
      throw Exception('Please sign in again before uploading documents.');
    }

    const allowedTypes = {'degree', 'license', 'clinic_registration'};

    if (!allowedTypes.contains(docType)) {
      throw ArgumentError('Invalid document type: $docType');
    }

    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}_$safeName';

    final bucket = _client.storage.from(StorageBuckets.vetDocuments);

    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: false),
    );

    try {
      await _client.from(DbTables.vetDocuments).insert({
        'vet_id': userId,
        'doc_type': docType,
        'file_path': path,
      });

      return path;
    } catch (_) {
      // Database insert fail ho to uploaded file bhi clean karo.
      try {
        await bucket.remove([path]);
      } catch (_) {
        // Original database error preserve karo.
      }
      rethrow;
    }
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

  Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    final response = await _client
        .from(DbTables.profiles)
        .select('''
        id,
        email,
        full_name,
        phone,
        role,
        account_status,
        vet_profiles!vet_profiles_user_id_fkey(
          user_id,
          verification_status,
          rejection_reason,
          reviewed_at
        )
      ''')
        .eq('id', userId)
        .maybeSingle();

    return response;
  }
}
