import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

/// Explicit session states strictly adhering to the authentication architecture.
enum SessionStatus {
  initial,
  loading,
  unauthenticated,
  emailVerificationPending,
  profileIncomplete,
  authenticated,
  error,
}

class SessionState extends Equatable {
  const SessionState({
    required this.status,
    this.user,
    this.profile,
    this.isEmailVerified = false,
    this.isProfileCompleted = false,
    this.authProvider,
    this.isPasswordRecovery = false,
    this.errorMessage,
    this.authNotice,
  });

  const SessionState.initial() : this(status: SessionStatus.initial);

  const SessionState.loading() : this(status: SessionStatus.loading);

  const SessionState.unauthenticated({String? authNotice})
      : this(status: SessionStatus.unauthenticated, authNotice: authNotice);

  final SessionStatus status;
  final AuthUser? user;
  final UserProfile? profile;
  final bool isEmailVerified;
  final bool isProfileCompleted;
  final String? authProvider;
  final bool isPasswordRecovery;
  final String? errorMessage;

  /// User-facing notification, e.g. when an email link has expired.
  final String? authNotice;

  bool get isAuthenticated => status == SessionStatus.authenticated;
  bool get isLoading =>
      status == SessionStatus.initial || status == SessionStatus.loading;
  bool get isProfileIncomplete => status == SessionStatus.profileIncomplete;
  bool get isEmailVerificationPending =>
      status == SessionStatus.emailVerificationPending;
  bool get isUnauthenticated => status == SessionStatus.unauthenticated;

  SessionState copyWith({
    SessionStatus? status,
    AuthUser? user,
    UserProfile? profile,
    bool? isEmailVerified,
    bool? isProfileCompleted,
    String? authProvider,
    bool? isPasswordRecovery,
    String? errorMessage,
    String? authNotice,
    bool clearProfile = false,
    bool clearError = false,
    bool clearAuthNotice = false,
  }) {
    return SessionState(
      status: status ?? this.status,
      user: user ?? this.user,
      profile: clearProfile ? null : profile ?? this.profile,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isProfileCompleted: isProfileCompleted ?? this.isProfileCompleted,
      authProvider: authProvider ?? this.authProvider,
      isPasswordRecovery: isPasswordRecovery ?? this.isPasswordRecovery,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      authNotice: clearAuthNotice ? null : authNotice ?? this.authNotice,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        profile,
        isEmailVerified,
        isProfileCompleted,
        authProvider,
        isPasswordRecovery,
        errorMessage,
        authNotice,
      ];
}

/// Central session management orchestrating Supabase Auth state changes,
/// email verification, and profile completion.
@lazySingleton
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._watchAuthChanges, this._getMyProfile)
      : super(const SessionState.initial());

  final WatchAuthChanges _watchAuthChanges;
  final GetMyProfile _getMyProfile;

  StreamSubscription<AuthStateChange>? _subscription;
  bool _started = false;
  String? _resolvingUserId;

  Future<void> start({bool force = false}) async {
    if (_started && !force) return;
    _started = true;

    emit(const SessionState.loading());
    await _subscription?.cancel();

    _subscription = _watchAuthChanges().listen(
      _onAuthChange,
      onError: (Object error) {
        emit(
          const SessionState(
            status: SessionStatus.error,
            errorMessage:
                'Your session could not be loaded. Please check your connection.',
          ),
        );
      },
    );

    final currentUser = _watchAuthChanges.currentUser;
    if (currentUser == null) {
      emit(const SessionState.unauthenticated());
      return;
    }
    await _resolveSession(currentUser);
  }

  void _onAuthChange(AuthStateChange change) {
    switch (change.event) {
      case AuthEvent.signedOut:
        _resolvingUserId = null;
        emit(const SessionState.unauthenticated());
        break;

      case AuthEvent.passwordRecovery:
        final user = change.user;
        if (user != null) {
          _resolveSession(user, isPasswordRecovery: true);
        }
        break;

      case AuthEvent.tokenRefreshed:
        final user = change.user;
        if (user == null) return;
        if (state.user == null || state.profile == null) {
          _resolveSession(user,
              isPasswordRecovery: state.isPasswordRecovery);
        } else {
          emit(state.copyWith(user: user));
        }
        break;

      case AuthEvent.authError:
        if (state.user != null) {
          emit(
            state.copyWith(
              authNotice: change.message ??
                  'That confirmation or recovery link is invalid or has expired.',
            ),
          );
          return;
        }
        _resolvingUserId = null;
        emit(
          SessionState.unauthenticated(
            authNotice: change.message ??
                'That confirmation or recovery link is invalid or has expired.',
          ),
        );
        break;

      case AuthEvent.initialSession:
      case AuthEvent.signedIn:
      case AuthEvent.userUpdated:
        final user = change.user;
        if (user == null) {
          emit(const SessionState.unauthenticated());
          return;
        }
        _resolveSession(
          user,
          isPasswordRecovery: state.isPasswordRecovery,
        );
        break;

      case AuthEvent.unknown:
        break;
    }
  }

  /// Evaluates authentication, email confirmation, and profile completion independently.
  Future<void> _resolveSession(
    AuthUser user, {
    bool isPasswordRecovery = false,
  }) async {
    _resolvingUserId = user.id;

    final isGoogle = user.isGoogle;
    // Email is verified if Supabase email_confirmed_at is set OR if authenticated via Google.
    final isEmailVerified = isGoogle || user.isEmailVerified;
    final provider = isGoogle ? 'google' : (user.authProvider ?? 'email');

    // 1. Check Email Verification
    if (!isEmailVerified) {
      emit(
        SessionState(
          status: SessionStatus.emailVerificationPending,
          user: user,
          isEmailVerified: false,
          isProfileCompleted: false,
          authProvider: provider,
          isPasswordRecovery: isPasswordRecovery,
        ),
      );
      return;
    }

    // 2. Email is verified: fetch Profile from Postgres (source of truth)
    emit(
      state.copyWith(
        status: SessionStatus.loading,
        user: user,
        isEmailVerified: true,
        authProvider: provider,
        isPasswordRecovery: isPasswordRecovery,
        clearError: true,
      ),
    );

    final result = await _getMyProfile();
    if (isClosed || _resolvingUserId != user.id) return;

    result.fold(
      onSuccess: (profile) {
        final isComplete = profile != null && profile.isComplete;
        emit(
          SessionState(
            status: isComplete
                ? SessionStatus.authenticated
                : SessionStatus.profileIncomplete,
            user: user,
            profile: profile,
            isEmailVerified: true,
            isProfileCompleted: isComplete,
            authProvider: provider,
            isPasswordRecovery: isPasswordRecovery,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          SessionState(
            status: SessionStatus.error,
            user: user,
            profile: state.profile,
            isEmailVerified: true,
            isProfileCompleted: false,
            authProvider: provider,
            isPasswordRecovery: isPasswordRecovery,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  /// Reloads the profile from PostgreSQL after profile setup or edits.
  Future<void> refreshProfile() async {
    final user = state.user;
    if (user == null) return;
    final result = await _getMyProfile();
    if (isClosed) return;
    result.fold(
      onSuccess: (profile) {
        final isComplete = profile != null && profile.isComplete;
        emit(
          state.copyWith(
            profile: profile,
            isProfileCompleted: isComplete,
            status: isComplete
                ? SessionStatus.authenticated
                : SessionStatus.profileIncomplete,
          ),
        );
      },
      onFailure: (_) {
        // Keep existing state on failure; don't clobber with loading.
      },
    );
  }

  Future<void> completePasswordRecovery() async {
    if (!state.isPasswordRecovery) return;
    final user = state.user;
    if (user == null) {
      emit(const SessionState.unauthenticated());
      return;
    }
    await _resolveSession(user);
  }

  void clearAuthNotice() {
    if (state.authNotice == null) return;
    emit(state.copyWith(clearAuthNotice: true));
  }

  Future<void> retry() => start(force: true);

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
