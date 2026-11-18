import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.email = '',
    this.requiresEmailVerification = false,
  });

  final FormStatus status;
  final String? errorMessage;
  final String email;
  final bool requiresEmailVerification;

  bool get isSubmitting => status == FormStatus.submitting;

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    email,
    requiresEmailVerification,
  ];
}

@injectable
class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._signUp, this._signInWithGoogle)
    : super(const RegisterState());

  final SignUp _signUp;
  final SignInWithGoogle _signInWithGoogle;

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (state.isSubmitting) return;
    emit(const RegisterState(status: FormStatus.submitting));

    final result = await _signUp(
      email: email,
      password: password,
      fullName: fullName,
    );
    if (isClosed) return;
    result.fold(
      onSuccess: (signUp) => emit(
        RegisterState(
          status: FormStatus.success,
          email: email.trim(),
          requiresEmailVerification: !signUp.hasSession,
        ),
      ),
      onFailure: (failure) => emit(
        RegisterState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  void clearError() {
    if (state.status == FormStatus.failure) emit(const RegisterState());
  }

  Future<void> signInWithGoogle() async {
    if (state.isSubmitting) return;
    emit(const RegisterState(status: FormStatus.submitting));

    final result = await _signInWithGoogle();
    if (isClosed) return;
    result.fold(
      onSuccess: (_) => emit(const RegisterState(status: FormStatus.success)),
      onFailure: (failure) => emit(
        RegisterState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
