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
      });

  final String title;
  final String message;
  final bool isNetwork;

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
      return const AppException(
        'File upload failed. Please try again.',
        title: 'Upload failed',
      );
    }

    if (error is PostgrestException && error.code == '23505') {
      return const AppException(
        'This record already exists.',
        title: 'Already exists',
      );
    }

    debugPrint('Unhandled error: $error');
    return const AppException('Please try again in a moment.');
  }

  @override
  String toString() => message;
}
