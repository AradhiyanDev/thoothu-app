import 'dart:async';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/error/failures.dart';

/// Single place that translates infrastructure exceptions into user-facing
/// domain failures.
abstract final class ErrorMapper {
  static AppFailure map(Object error, [StackTrace? stackTrace]) {
    if (error is AppFailure) return error;

    if (error is AuthException) {
      return AuthFailure(
        _friendlyAuthMessage(error),
        error.code ?? error.statusCode,
      );
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        final details = '${error.message} ${error.details ?? ''}'.toLowerCase();
        if (details.contains('username')) {
          return const ConflictFailure(
            'That username is already taken. Try another one.',
            '23505',
          );
        }
        return const ConflictFailure(
          'This Request already exists. Please try something else.',
          '23505',
        );
      }
      if (error.code == '42501') {
        return const PermissionFailure(
          'You do not have permission to perform this action.',
          '42501',
        );
      }
      if (error.code == 'PGRST116') {
        return const NotFoundFailure(
          'We could not find what you were looking for.',
        );
      }
      return ServerFailure(
        error.message.isEmpty
            ? 'The server could not complete the request.'
            : error.message,
        error.code,
      );
    }

    if (error is StorageException) {
      return ServerFailure(
        error.message.isEmpty
            ? 'The file could not be uploaded. Please try again.'
            : error.message,
        error.statusCode,
      );
    }

    if (error is FunctionException) {
      return ServerFailure(
        'The service is temporarily unavailable. Please try again.',
        error.status.toString(),
      );
    }

    if (error is SocketException || error is TimeoutException) {
      return const NetworkFailure();
    }

    if (error is GoogleSignInException) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const AuthFailure('Google sign-in was cancelled.');
      }
      return AuthFailure(
        error.description ?? 'Google sign-in could not be completed.',
      );
    }

    if (error is FormatException) {
      return const ServerFailure('We received an unexpected response.');
    }

    return const UnknownFailure();
  }

  static String _friendlyAuthMessage(AuthException error) {
    final message = error.message.toLowerCase();
    final code = error.code?.toLowerCase() ?? '';

    if (code == 'otp_expired' ||
        code == 'access_denied' ||
        code == 'invalid_token' ||
        code == 'flow_state_expired' ||
        code == 'flow_state_not_found' ||
        code == 'bad_code_verifier' ||
        message.contains('email link is invalid or has expired') ||
        message.contains('link is invalid or has expired') ||
        message.contains('code verifier could not be found') ||
        message.contains('invalid or expired token')) {
      return 'That email link is invalid or has expired. Request a new one.';
    }
    if (code.contains('invalid_credentials') ||
        message.contains('invalid login credentials')) {
      return 'The email or password is incorrect.';
    }
    if (code.contains('email_not_confirmed') ||
        message.contains('email not confirmed')) {
      return 'Please verify your email address first.';
    }
    if (code.contains('user_already_exists') ||
        message.contains('already registered')) {
      return 'An account with this email already exists.';
    }
    if (code.contains('same_password')) {
      return 'Please choose a password you have not used before.';
    }
    if (code.contains('weak_password')) {
      return 'Please choose a stronger password.';
    }
    if (code.contains('reauthentication_needed')) {
      return 'Please sign in again to continue.';
    }
    if (code.contains('session_expired') || code.contains('session_missing')) {
      return 'Your session has expired. Please sign in again.';
    }
    if (code.contains('over_email_send_rate_limit') ||
        message.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (error.statusCode == '429') {
      return 'Too many attempts. Please try again shortly.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'Check your connection and try again.';
    }
    return error.message.isEmpty
        ? 'Authentication failed. Please try again.'
        : error.message;
  }
}
