import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class VerifyEmailState extends Equatable {
  const VerifyEmailState({
    this.email = '',
    this.status = FormStatus.idle,
    this.errorMessage,
    this.infoMessage,
    this.isResending = false,
    this.resendCooldown = 0,
  });

  final String email;
  final FormStatus status;
  final String? errorMessage;
  final String? infoMessage;
  final bool isResending;

  /// Seconds remaining before another confirmation email can be requested.
  final int resendCooldown;

  bool get isSubmitting => status == FormStatus.submitting;

  bool get canResend => !isSubmitting && !isResending && resendCooldown == 0;

  VerifyEmailState copyWith({
    String? email,
    FormStatus? status,
    String? errorMessage,
    String? infoMessage,
    bool? isResending,
    int? resendCooldown,
    bool clearMessages = false,
  }) => VerifyEmailState(
    email: email ?? this.email,
    status: status ?? this.status,
    errorMessage: clearMessages ? null : errorMessage ?? this.errorMessage,
    infoMessage: clearMessages ? null : infoMessage ?? this.infoMessage,
    isResending: isResending ?? this.isResending,
    resendCooldown: resendCooldown ?? this.resendCooldown,
  );

  @override
  List<Object?> get props => [
    email,
    status,
    errorMessage,
    infoMessage,
    isResending,
    resendCooldown,
  ];
}

@injectable
class VerifyEmailCubit extends Cubit<VerifyEmailState> {
  VerifyEmailCubit(this._verifySignUpOtp, this._resendSignUpOtp)
    : super(const VerifyEmailState());

  final VerifySignUpOtp _verifySignUpOtp;
  final ResendSignUpOtp _resendSignUpOtp;

  Timer? _cooldownTimer;

  void initWithEmail(String email) {
    _cooldownTimer?.cancel();
    emit(VerifyEmailState(email: email));
  }

  Future<void> verify(String token) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(status: FormStatus.submitting, clearMessages: true));

    final result = await _verifySignUpOtp(email: state.email, token: token);
    if (isClosed) return;
    result.fold(
      onSuccess: (_) => emit(state.copyWith(status: FormStatus.success)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> resend() async {
    if (!state.canResend || state.email.isEmpty) return;
    emit(state.copyWith(isResending: true, clearMessages: true));

    final result = await _resendSignUpOtp(state.email);
    if (isClosed) return;
    result.fold(
      onSuccess: (_) {
        emit(
          state.copyWith(
            isResending: false,
            infoMessage: 'A fresh confirmation link is on its way.',
          ),
        );
        _startCooldown();
      },
      onFailure: (failure) => emit(
        state.copyWith(isResending: false, errorMessage: failure.message),
      ),
    );
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    emit(state.copyWith(resendCooldown: 60));

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final remaining = state.resendCooldown - 1;
      if (remaining <= 0) {
        timer.cancel();
        emit(state.copyWith(resendCooldown: 0));
      } else {
        emit(state.copyWith(resendCooldown: remaining));
      }
    });
  }

  @override
  Future<void> close() {
    _cooldownTimer?.cancel();
    return super.close();
  }
}
