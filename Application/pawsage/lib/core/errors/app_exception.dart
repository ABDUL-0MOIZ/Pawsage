import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Har technical error ko user-friendly message mein badalta hai.
/// UI ko kabhi raw Supabase error nahi dikhana.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  factory AppException.from(Object error) {
    if (error is AppException) return error;

    if (error is SocketException) {
      return const AppException('No internet connection. Please try again.');
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('already registered') || msg.contains('already exists')) {
        return const AppException('This email is already registered.');
      }
      if (msg.contains('invalid login credentials')) {
        return const AppException('Wrong email or password.');
      }
      if (msg.contains('email not confirmed')) {
        return const AppException('Please verify your email first.');
      }
      if (msg.contains('rate limit') || msg.contains('too many')) {
        return const AppException('Too many attempts. Please wait a moment.');
      }
      return AppException(error.message);
    }

    if (error is StorageException) {
      return const AppException('File upload failed. Please try again.');
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        return const AppException('This record already exists.');
      }
      return const AppException('Something went wrong. Please try again.');
    }

    return const AppException('Something went wrong. Please try again.');
  }

  @override
  String toString() => message;
}
