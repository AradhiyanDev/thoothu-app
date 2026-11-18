import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';

abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthStateChange> get authStateChanges;

  Future<Result<AuthUser>> signInWithPassword({
    required String email,
    required String password,
  });

  Future<Result<SignUpResult>> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<Result<void>> signInWithGoogle();

  Future<Result<void>> signOut();

  Future<Result<void>> sendPasswordReset(String email);

  Future<Result<void>> updatePassword(String newPassword);

  Future<Result<void>> verifySignUpOtp({
    required String email,
    required String token,
  });

  Future<Result<void>> resendSignUpOtp(String email);

  Future<Result<void>> deleteAccount();
}
