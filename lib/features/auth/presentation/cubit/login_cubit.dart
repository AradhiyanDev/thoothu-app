import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class LoginState extends Equatable {
  const LoginState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.errorCode,
    this.unverifiedEmail,
  });

  final FormStatus status;
  final String? errorMessage;
  final String? errorCode;

  /// Set when Supabase rejects the sign-in because the email address has not
  /// been confirmed yet.
  final String? unverifiedEmail;

  bool get isSubmitting => status == FormStatus.submitting;

  bool get requiresEmailVerification => unverifiedEmail != null;

  @override
  List<Object?> get props => [status, errorMessage, errorCode, unverifiedEmail];
}

@injectable
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._signIn, this._signInWithGoogle) : super(const LoginState());

  final SignIn _signIn;
  final SignInWithGoogle _signInWithGoogle;

  Future<void> signIn({required String email, required String password}) async {
    if (state.isSubmitting) return;
    emit(const LoginState(status: FormStatus.submitting));

    final result = await _signIn(email: email, password: password);
    if (isClosed) return;
    result.fold(
      onSuccess: (_) => emit(const LoginState(status: FormStatus.success)),
      onFailure: (failure) {
        final code = failure.code?.toLowerCase();
        emit(
          LoginState(
            status: FormStatus.failure,
            errorMessage: failure.message,
            errorCode: failure.code,
            unverifiedEmail: code == 'email_not_confirmed'
                ? email.trim()
                : null,
          ),
        );
      },
    );
  }

  Future<void> signInWithGoogle() async {
    if (state.isSubmitting) return;
    emit(const LoginState(status: FormStatus.submitting));

    final result = await _signInWithGoogle();
    if (isClosed) return;
    result.fold(
      onSuccess: (_) => emit(const LoginState(status: FormStatus.success)),
      onFailure: (failure) => emit(
        LoginState(
          status: FormStatus.failure,
          errorMessage: failure.message,
          errorCode: failure.code,
        ),
      ),
    );
  }

  void clearError() {
    if (state.status == FormStatus.failure) emit(const LoginState());
  }
}
