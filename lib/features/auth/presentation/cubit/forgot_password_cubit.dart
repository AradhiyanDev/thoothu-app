import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.email = '',
  });

  final FormStatus status;
  final String? errorMessage;
  final String email;

  bool get isSubmitting => status == FormStatus.submitting;
  bool get isSent => status == FormStatus.success;

  @override
  List<Object?> get props => [status, errorMessage, email];
}

@injectable
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit(this._sendPasswordReset)
    : super(const ForgotPasswordState());

  final SendPasswordReset _sendPasswordReset;

  Future<void> send(String email) async {
    if (state.isSubmitting) return;
    emit(const ForgotPasswordState(status: FormStatus.submitting));

    final result = await _sendPasswordReset(email);
    if (isClosed) return;
    result.fold(
      onSuccess: (_) => emit(
        ForgotPasswordState(status: FormStatus.success, email: email.trim()),
      ),
      onFailure: (failure) => emit(
        ForgotPasswordState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  void clearError() {
    if (state.status == FormStatus.failure) emit(const ForgotPasswordState());
  }
}
