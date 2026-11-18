import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:thoothu/core/config/app_config.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/error_mapper.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/auth/data/models/auth_user_model.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';

@injectable
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._supabase, this._googleSignIn);

  final SupabaseClient _supabase;
  final GoogleSignIn _googleSignIn;

  GoTrueClient get _auth => _supabase.auth;

  AuthUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : AuthUserModel.fromUser(user).toEntity();
  }

  Stream<AuthStateChange> get authStateChanges {
    return _auth.onAuthStateChange.transform<AuthStateChange>(
      StreamTransformer.fromHandlers(
        handleData: (state, sink) {
          final user = state.session?.user;
          sink.add(
            AuthStateChange(
              event: _mapEvent(state.event),
              user: user == null
                  ? null
                  : AuthUserModel.fromUser(user).toEntity(),
            ),
          );
        },
        handleError: (error, stackTrace, sink) {
          // The Supabase deep-link observer reports an expired or invalid
          // confirmation/recovery link as an AuthException on this stream.
          // Convert those into a normal state change so the UI can explain
          // what happened instead of showing the generic session error.
          if (_isAuthLinkError(error)) {
            sink.add(
              AuthStateChange(
                event: AuthEvent.authError,
                message: ErrorMapper.map(error, stackTrace).message,
              ),
            );
            return;
          }
          sink.addError(error, stackTrace);
        },
      ),
    );
  }

  Future<AuthUser> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthFailure('Sign in failed. Please try again.');
    }
    return AuthUserModel.fromUser(user).toEntity();
  }

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName.trim()},
      emailRedirectTo: AppConfig.authCallbackUrl,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthFailure(
        'The account could not be created. If it already exists, try signing in.',
      );
    }
    // Supabase does not error on duplicate sign-up by default (to prevent email
    // enumeration). Instead it returns the existing user with an empty
    // identities list. Detect that and surface a friendly message.
    if (user.identities == null || user.identities!.isEmpty) {
      throw const AuthFailure(
        'An account with this email already exists. Please sign in.',
      );
    }
    return SignUpResult(
      user: AuthUserModel.fromUser(user).toEntity(),
      hasSession: response.session != null,
    );
  }

  Future<void> signInWithGoogle() async {
    // Trigger native Google account selection (iOS/Android)
    // Do not open external browser; use the google_sign_in package.
    final googleUser = await _googleSignIn.authenticate();

    // Obtain the ID token from the Google Sign-In result
    final googleAuth = googleUser.authentication;

    if (googleAuth.idToken == null) {
      throw const AuthFailure(
        'Failed to obtain Google ID token. Please try again.',
      );
    }

    // Authenticate with Supabase using the ID token
    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: googleAuth.idToken!,
    );
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // A Google session may not exist (email/password sign-in).
    }
    await _auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.resetPasswordForEmail(
      email,
      redirectTo: AppConfig.passwordResetRedirectUrl,
    );
  }

  Future<void> updatePassword(String newPassword) async {
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> deleteAccount() async {
    final userId = _auth.currentUser?.id;
    if (userId == null) {
      throw const AuthFailure('Please sign in to continue.');
    }

    // Storage objects do not cascade with auth.users, so remove every avatar
    // file owned by this user before the account itself is deleted. This must
    // happen while the session is still valid (the delete policy requires it).
    await _deleteAvatarFiles(userId);

    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // A Google session may not exist (email/password sign-in).
    }

    await _supabase.rpc('delete_my_account');

    // A server sign-out would fail now that the user no longer exists, so
    // only clear the local session. This is best-effort: the account is
    // already gone, so a failure here must not be reported as a deletion
    // failure.
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Ignore; the UI navigates to login based on the cubit's success state.
    }
  }

  Future<void> _deleteAvatarFiles(String userId) async {
    const pageSize = 100;
    final paths = <String>[];
    var offset = 0;
    while (true) {
      final files = await _supabase.storage
          .from(AppConstants.avatarsBucket)
          .list(
            path: userId,
            searchOptions: SearchOptions(limit: pageSize, offset: offset),
          );
      if (files.isEmpty) break;
      for (final file in files) {
        // Storage list returns folders with a null id; avatars are flat files.
        if (file.id == null) continue;
        paths.add('$userId/${file.name}');
      }
      if (files.length < pageSize) break;
      offset += files.length;
    }

    if (paths.isEmpty) return;

    const removalChunkSize = 100;
    for (var i = 0; i < paths.length; i += removalChunkSize) {
      final chunk = paths.sublist(
        i,
        i + removalChunkSize > paths.length
            ? paths.length
            : i + removalChunkSize,
      );
      await _supabase.storage.from(AppConstants.avatarsBucket).remove(chunk);
    }
  }

  Future<void> verifySignUpOtp({
    required String email,
    required String token,
  }) async {
    await _auth.verifyOTP(type: OtpType.email, email: email, token: token);
  }

  Future<void> resendSignUpOtp(String email) async {
    await _auth.resend(
      type: OtpType.signup,
      email: email,
      emailRedirectTo: AppConfig.authCallbackUrl,
    );
  }

  bool _isAuthLinkError(Object error) {
    if (error is! AuthException) return false;

    final code = (error.code ?? '').toLowerCase();
    final status = (error.statusCode ?? '').toLowerCase();
    final message = error.message.toLowerCase();

    return code == 'access_denied' ||
        code == 'otp_expired' ||
        code == 'invalid_token' ||
        code == 'flow_state_expired' ||
        code == 'flow_state_not_found' ||
        code == 'bad_code_verifier' ||
        status == 'access_denied' ||
        status == 'otp_expired' ||
        status == 'flow_state_expired' ||
        status == 'flow_state_not_found' ||
        message.contains('email link is invalid or has expired') ||
        message.contains('link is invalid or has expired') ||
        message.contains('code verifier could not be found');
  }

  AuthEvent _mapEvent(AuthChangeEvent event) => switch (event) {
    AuthChangeEvent.initialSession => AuthEvent.initialSession,
    AuthChangeEvent.signedIn => AuthEvent.signedIn,
    AuthChangeEvent.signedOut => AuthEvent.signedOut,
    AuthChangeEvent.tokenRefreshed => AuthEvent.tokenRefreshed,
    AuthChangeEvent.userUpdated => AuthEvent.userUpdated,
    AuthChangeEvent.passwordRecovery => AuthEvent.passwordRecovery,
    _ => AuthEvent.unknown,
  };
}