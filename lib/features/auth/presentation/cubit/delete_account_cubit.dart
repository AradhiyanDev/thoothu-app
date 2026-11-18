import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/notifications/presentation/cubit/notification_cubit.dart';

class DeleteAccountState extends Equatable {
  const DeleteAccountState({this.status = FormStatus.idle, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

@injectable
class DeleteAccountCubit extends Cubit<DeleteAccountState> {
  DeleteAccountCubit(this._deleteAccount, this._notificationCubit)
    : super(const DeleteAccountState());

  final DeleteAccount _deleteAccount;
  final NotificationCubit _notificationCubit;

  Future<void> deleteAccount() async {
    if (state.isSubmitting) return;
    emit(const DeleteAccountState(status: FormStatus.submitting));

    // Remove this device's token while the session is still valid, then drop
    // local notification state before deleting the account.
    await _notificationCubit.prepareForSignOut();
    final result = await _deleteAccount();
    if (isClosed) return;

    result.fold(
      onSuccess: (_) =>
          emit(const DeleteAccountState(status: FormStatus.success)),
      onFailure: (failure) => emit(
        DeleteAccountState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
