import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';

@injectable
class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUser>> call({
    required String email,
    required String password,
  }) => _repository.signInWithPassword(email: email.trim(), password: password);
}

@injectable
class SignUp {
  const SignUp(this._repository);

  final AuthRepository _repository;

  Future<Result<SignUpResult>> call({
    required String email,
    required String password,
    required String fullName,
  }) => _repository.signUp(
    email: email.trim(),
    password: password,
    fullName: fullName.trim(),
  );
}

@injectable
class SignInWithGoogle {
  const SignInWithGoogle(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.signInWithGoogle();
}

@injectable
class SignOut {
  const SignOut(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.signOut();
}

@injectable
class SendPasswordReset {
  const SendPasswordReset(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call(String email) =>
      _repository.sendPasswordReset(email.trim());
}

@injectable
class UpdatePassword {
  const UpdatePassword(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call(String password) =>
      _repository.updatePassword(password);
}

@injectable
class VerifySignUpOtp {
  const VerifySignUpOtp(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({required String email, required String token}) =>
      _repository.verifySignUpOtp(email: email.trim(), token: token.trim());
}

@injectable
class ResendSignUpOtp {
  const ResendSignUpOtp(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call(String email) =>
      _repository.resendSignUpOtp(email.trim());
}

@injectable
class DeleteAccount {
  const DeleteAccount(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.deleteAccount();
}

@injectable
class WatchAuthChanges {
  const WatchAuthChanges(this._repository);

  final AuthRepository _repository;

  AuthUser? get currentUser => _repository.currentUser;

  Stream<AuthStateChange> call() => _repository.authStateChanges;
}
