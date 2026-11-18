import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/notifications/presentation/cubit/notification_cubit.dart';

class LogoutState extends Equatable {
  const LogoutState({this.status = FormStatus.idle, this.errorMessage});

  final FormStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}

@injectable
class LogoutCubit extends Cubit<LogoutState> {
  LogoutCubit(this._signOut, this._notificationCubit)
    : super(const LogoutState());

  final SignOut _signOut;
  final NotificationCubit _notificationCubit;

  Future<void> logout() async {
    if (state.isSubmitting) return;
    emit(const LogoutState(status: FormStatus.submitting));

    await _notificationCubit.prepareForSignOut();
    final result = await _signOut();
    if (isClosed) return;

    result.fold(
      onSuccess: (_) => emit(const LogoutState(status: FormStatus.success)),
      onFailure: (failure) => emit(
        LogoutState(status: FormStatus.failure, errorMessage: failure.message),
      ),
    );
  }
}
