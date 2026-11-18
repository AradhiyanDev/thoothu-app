import 'package:equatable/equatable.dart';

/// Domain-level failure. The presentation layer only ever sees this type,
/// never raw Supabase/network exceptions.
sealed class AppFailure extends Equatable {
  const AppFailure(this.message, [this.code]);

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class AuthFailure extends AppFailure {
  const AuthFailure(super.message, [super.code]);
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, [super.code]);
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message, [super.code]);
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure([
    super.message = 'No internet connection. Please try again.',
    super.code,
  ]);
}

final class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, [super.code]);
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message, [super.code]);
}

final class ServerFailure extends AppFailure {
  const ServerFailure([
    super.message = 'Something went wrong. Please try again.',
    super.code,
  ]);
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure([
    super.message = 'An unexpected error occurred.',
    super.code,
  ]);
}
