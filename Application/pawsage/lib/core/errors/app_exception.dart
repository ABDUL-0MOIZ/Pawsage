import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Har technical error ko title + saaf message mein badalta hai.
/// UI ko kabhi raw Supabase / socket error nahi dikhana.
class AppException implements Exception {
  const AppException(
    this.message, {
    this.title = 'Something went wrong',
    this.isNetwork = false,
    this.isInfo = false,
  });

  final String title;
  final String message;
  final bool isNetwork;
  final bool isInfo;

  static const _offline = AppException(
    'We could not reach the server. Please check your internet '
    'connection and try again.',
    title: 'Connection problem',
    isNetwork: true,
  );

  static const _networkHints = [
    'SocketException',
    'Failed host lookup',
    'ClientException',
    'TimeoutException',
    'HandshakeException',
    'Connection refused',
    'Connection reset',
    'Network is unreachable',
  ];

  factory AppException.from(Object error) {
    if (error is AppException) return error;

    // Supabase network error ko AuthRetryableFetchException mein lapet deta hai,
    // is liye type ke saath saath text bhi dekhte hain
    final text = error.toString();
    if (error is SocketException ||
        error is TimeoutException ||
        _networkHints.any(text.contains)) {
      return _offline;
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();

      // Signup can succeed while email confirmation is still pending.
      // This is guidance for the user, not an authentication failure.
      if (msg.startsWith('account created.')) {
        return AppException(
          error.message,
          title: 'Account created',
          isInfo: true,
        );
      }

      if (msg.contains('already registered') || msg.contains('already exists')) {
        return const AppException(
          'An account with this email already exists. Try signing in instead.',
          title: 'Account exists',
        );
      }
      if (msg.contains('invalid login credentials')) {
        return const AppException(
          'The email or password you entered is incorrect.',
          title: 'Sign in failed',
        );
      }
      if (msg.contains('email not confirmed')) {
        return const AppException(
          'Please verify your email first, then try again.',
          title: 'Email not verified',
        );
      }
      if (msg.contains('rate limit') || msg.contains('too many')) {
        return const AppException(
          'Please wait a moment before trying again.',
          title: 'Too many attempts',
        );
      }
      if (msg.contains('different from the old password')) {
        return const AppException(
          'Your new password must be different from your current one.',
          title: 'Choose a new password',
        );
      }
      if (msg.contains('session missing') || msg.contains('expired')) {
        return const AppException(
          'This reset link has expired or was already used. '
          'Please request a new one.',
          title: 'Link expired',
        );
      }
      if (msg.contains('weak password') || msg.contains('at least')) {
        return const AppException(
          'Use at least 8 characters with a number and a special symbol.',
          title: 'Weak password',
        );
      }
      return AppException(error.message);
    }

    if (error is StorageException) {
      return AppException(
        'File upload failed. Please try again.${_debugDetail(error.statusCode, error.message)}',
        title: 'Upload failed',
      );
    }

    if (error is PostgrestException) return _fromPostgrest(error);

    debugPrint('Unhandled error: $error');
    return const AppException('Please try again in a moment.');
  }

  /// Debug build mein asli wajah dikhao, release mein kabhi nahi.
  static String _debugDetail(String? code, String message) =>
      kDebugMode ? '\n($code: $message)' : '';

  static AppException _fromPostgrest(PostgrestException e) {
    final detail = _debugDetail(e.code, e.message);
    switch (e.code) {
      case '23505':
        if (e.message.contains('vet_profiles_license_number_key')) {
          return const AppException(
            'This veterinary license or registration number is already registered. '
            'Please check the number and try again.',
            title: 'Duplicate registration number',
          );
        }
        return AppException(
          'This record already exists.$detail',
          title: 'Already exists',
        );
      case '23502':
        return AppException(
          'A required detail is missing. Please check the form and try again.$detail',
          title: 'Missing information',
        );
      case '23503':
        return AppException(
          'This record is linked to something that does not exist.$detail',
          title: 'Invalid reference',
        );
      case '23514':
        return AppException(
          'One of the values is not allowed.$detail',
          title: 'Invalid value',
        );
      case '42501':
        return AppException(
          'You do not have permission to do this.$detail',
          title: 'Permission denied',
        );
      default:
        debugPrint('Unhandled database error: ${e.code} ${e.message}');
        return AppException('Please try again in a moment.$detail');
    }
  }

  @override
  String toString() => message;
}
