import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class ResetPasswordState extends Equatable {
  const ResetPasswordState({this.status = FormStatus.idle, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

@injectable
class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  ResetPasswordCubit(this._updatePassword) : super(const ResetPasswordState());

  final UpdatePassword _updatePassword;

  Future<void> update(String password) async {
    if (state.isSubmitting) return;
    emit(const ResetPasswordState(status: FormStatus.submitting));

    final result = await _updatePassword(password);
    if (isClosed) return;
    result.fold(
      onSuccess: (_) =>
          emit(const ResetPasswordState(status: FormStatus.success)),
      onFailure: (failure) => emit(
        ResetPasswordState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
