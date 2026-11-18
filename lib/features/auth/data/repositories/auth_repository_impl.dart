import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource);

  final AuthRemoteDataSource _remoteDataSource;

  @override
  AuthUser? get currentUser => _remoteDataSource.currentUser;

  @override
  Stream<AuthStateChange> get authStateChanges =>
      _remoteDataSource.authStateChanges;

  @override
  Future<Result<AuthUser>> signInWithPassword({
    required String email,
    required String password,
  }) => Result.guard(
    () =>
        _remoteDataSource.signInWithPassword(email: email, password: password),
  );

  @override
  Future<Result<SignUpResult>> signUp({
    required String email,
    required String password,
    required String fullName,
  }) => Result.guard(
    () => _remoteDataSource.signUp(
      email: email,
      password: password,
      fullName: fullName,
    ),
  );

  @override
  Future<Result<void>> signInWithGoogle() =>
      Result.guard(_remoteDataSource.signInWithGoogle);

  @override
  Future<Result<void>> signOut() => Result.guard(_remoteDataSource.signOut);

  @override
  Future<Result<void>> sendPasswordReset(String email) =>
      Result.guard(() => _remoteDataSource.sendPasswordReset(email));

  @override
  Future<Result<void>> updatePassword(String newPassword) =>
      Result.guard(() => _remoteDataSource.updatePassword(newPassword));

  @override
  Future<Result<void>> verifySignUpOtp({
    required String email,
    required String token,
  }) => Result.guard(
    () => _remoteDataSource.verifySignUpOtp(email: email, token: token),
  );

  @override
  Future<Result<void>> resendSignUpOtp(String email) =>
      Result.guard(() => _remoteDataSource.resendSignUpOtp(email));

  @override
  Future<Result<void>> deleteAccount() =>
      Result.guard(_remoteDataSource.deleteAccount);
}
