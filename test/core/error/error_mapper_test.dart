import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/error/error_mapper.dart';
import 'package:thoothu/core/error/failures.dart';

void main() {
  test('keeps an existing domain failure unchanged', () {
    const failure = ValidationFailure('Already friendly.');
    expect(ErrorMapper.map(failure), same(failure));
  });

  test('maps invalid credentials to a friendly auth message', () {
    final failure = ErrorMapper.map(
      const AuthException(
        'Invalid login credentials',
        code: 'invalid_credentials',
      ),
    );

    expect(failure, isA<AuthFailure>());
    expect(failure.message, 'The email or password is incorrect.');
    expect(failure.code, 'invalid_credentials');
  });

  test('maps an unconfirmed email', () {
    final failure = ErrorMapper.map(
      const AuthException(
        'Email not confirmed',
        code: 'email_not_confirmed',
      ),
    );

    expect(failure.message, 'Please verify your email address first.');
  });

  test('maps expired confirmation and recovery links', () {
    for (final error in const [
      AuthException('Email link is invalid or has expired', code: 'otp_expired'),
      AuthException('Invalid token', code: 'access_denied'),
      AuthException('Token has expired', code: 'invalid_token'),
      AuthException('flow state expired', code: 'flow_state_expired'),
      AuthException('code verifier could not be found'),
    ]) {
      final failure = ErrorMapper.map(error);
      expect(
        failure.message,
        'That email link is invalid or has expired. Request a new one.',
        reason: error.message,
      );
    }
  });

  test('maps same-password and session errors', () {
    expect(
      ErrorMapper.map(
        const AuthException('New password should differ', code: 'same_password'),
      ).message,
      'Please choose a password you have not used before.',
    );
    expect(
      ErrorMapper.map(
        const AuthException('reauthentication required', code: 'reauthentication_needed'),
      ).message,
      'Please sign in again to continue.',
    );
    expect(
      ErrorMapper.map(
        const AuthException('session missing', code: 'session_expired'),
      ).message,
      'Your session has expired. Please sign in again.',
    );
  });

  test('maps a duplicate username to a conflict', () {
    final failure = ErrorMapper.map(
      const PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
        details: 'Key (username)=(ada) already exists.',
      ),
    );

    expect(failure, isA<ConflictFailure>());
    expect(failure.message, 'That username is already taken. Try another one.');
  });

  test('maps a generic duplicate to a conflict', () {
    final failure = ErrorMapper.map(
      const PostgrestException(
        message: 'duplicate key value',
        code: '23505',
      ),
    );

    expect(failure, isA<ConflictFailure>());
  });

  test('maps permission errors', () {
    final failure = ErrorMapper.map(
      const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      ),
    );

    expect(failure, isA<PermissionFailure>());
    expect(failure.code, '42501');
  });

  test('maps missing PostgREST rows to not found', () {
    final failure = ErrorMapper.map(
      const PostgrestException(
        message: 'No rows found',
        code: 'PGRST116',
      ),
    );

    expect(failure, isA<NotFoundFailure>());
  });

  test('maps network errors and timeouts', () {
    expect(ErrorMapper.map(const SocketException('offline')), isA<NetworkFailure>());
    expect(ErrorMapper.map(TimeoutException('slow')), isA<NetworkFailure>());
  });

  test('maps malformed payloads to a server failure', () {
    expect(ErrorMapper.map(const FormatException('bad json')), isA<ServerFailure>());
  });

  test('falls back to an unknown failure', () {
    expect(ErrorMapper.map(StateError('unexpected')), isA<UnknownFailure>());
  });
}
