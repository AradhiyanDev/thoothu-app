import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.emailConfirmedAt,
    required this.createdAt,
    this.authProvider,
    this.fullName,
    this.userMetadata,
    this.appMetadata,
  });

  final String id;
  final String? email;
  final DateTime? emailConfirmedAt;
  final DateTime? createdAt;
  final String? authProvider;
  final String? fullName;
  final Map<String, dynamic>? userMetadata;
  final Map<String, dynamic>? appMetadata;

  bool get isEmailVerified => emailConfirmedAt != null;

  /// Determines whether the user authenticated using Google OAuth
  /// derived strictly from Supabase provider / identity metadata, never email domain.
  bool get isGoogle {
    final p = (authProvider ?? '').toLowerCase();
    if (p == 'google') return true;
    final providers = appMetadata?['providers'];
    if (providers is List) {
      return providers.map((e) => e.toString().toLowerCase()).contains('google');
    }
    return false;
  }

  @override
  List<Object?> get props => [
    id,
    email,
    emailConfirmedAt,
    createdAt,
    authProvider,
    fullName,
    userMetadata,
    appMetadata,
  ];
}

enum AuthEvent {
  initialSession,
  signedIn,
  signedOut,
  tokenRefreshed,
  userUpdated,
  passwordRecovery,
  authError,
  unknown,
}

class AuthStateChange extends Equatable {
  const AuthStateChange({required this.event, this.user, this.message});

  final AuthEvent event;
  final AuthUser? user;

  /// User-facing explanation for [AuthEvent.authError], such as an expired
  /// confirmation or recovery link.
  final String? message;

  @override
  List<Object?> get props => [event, user, message];
}

class SignUpResult extends Equatable {
  const SignUpResult({required this.user, required this.hasSession});

  final AuthUser user;

  /// False when Supabase requires the user to confirm their email before a
  /// session is issued.
  final bool hasSession;

  @override
  List<Object?> get props => [user, hasSession];
}
