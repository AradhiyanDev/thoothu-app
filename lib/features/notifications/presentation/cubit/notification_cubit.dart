import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/features/notifications/domain/services/push_notification_gateway.dart';
import 'package:thoothu/features/notifications/domain/usecases/notification_usecases.dart';

enum NotificationStatus {
  idle,
  registering,
  ready,
  denied,
  unavailable,
  failure,
}

class NotificationState extends Equatable {
  const NotificationState({
    this.status = NotificationStatus.idle,
    this.errorMessage,
  });

  final NotificationStatus status;
  final String? errorMessage;

  bool get isReady => status == NotificationStatus.ready;

  @override
  List<Object?> get props => [status, errorMessage];
}

@lazySingleton
class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(
    this._gateway,
    this._registerDeviceToken,
    this._removeDeviceToken,
  ) : super(const NotificationState());

  final PushNotificationGateway _gateway;
  final RegisterDeviceToken _registerDeviceToken;
  final RemoveDeviceToken _removeDeviceToken;

  StreamSubscription<String>? _tokenRefreshSubscription;
  String? _userId;
  String? _token;

  String get _platform => Platform.isIOS ? 'ios' : 'android';

  /// Called when a user becomes fully authenticated (profile exists).
  Future<void> onAuthenticated(String userId) async {
    if (_userId == userId && state.isReady) return;
    _userId = userId;
    emit(const NotificationState(status: NotificationStatus.registering));

    if (!_gateway.isAvailable) {
      emit(const NotificationState(status: NotificationStatus.unavailable));
      return;
    }

    final permission = await _gateway.requestPermission();
    if (isClosed || _userId != userId) return;
    if (permission == PushPermissionStatus.unavailable) {
      emit(const NotificationState(status: NotificationStatus.unavailable));
      return;
    }
    if (permission == PushPermissionStatus.denied) {
      emit(const NotificationState(status: NotificationStatus.denied));
      return;
    }

    final token = await _gateway.getToken();
    if (isClosed || _userId != userId) return;
    if (token == null || token.isEmpty) {
      emit(
        const NotificationState(
          status: NotificationStatus.failure,
          errorMessage:
              'This device could not be registered for notifications.',
        ),
      );
      return;
    }

    final result = await _registerDeviceToken(
      token: token,
      platform: _platform,
    );
    if (isClosed) return;
    result.fold(
      onSuccess: (_) {
        _token = token;
        _listenForTokenRefresh();
        emit(const NotificationState(status: NotificationStatus.ready));
      },
      onFailure: (failure) => emit(
        NotificationState(
          status: NotificationStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  /// Called when Supabase reports a signed-out session.
  Future<void> onSignedOut() async {
    _userId = null;
    _token = null;
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    if (!isClosed) emit(const NotificationState());
  }

  /// Removes this device's token while the session is still valid. Must be
  /// called before signing out so notifications stop reaching this device.
  Future<void> prepareForSignOut() async {
    final token = _token ?? await _gateway.getToken();
    if (token != null && token.isNotEmpty) {
      await _removeDeviceToken(token);
    }
    await onSignedOut();
  }

  void _listenForTokenRefresh() {
    _tokenRefreshSubscription ??= _gateway.tokenRefreshStream.listen((
      newToken,
    ) async {
      final userId = _userId;
      if (userId == null || newToken.isEmpty) return;
      final result = await _registerDeviceToken(
        token: newToken,
        platform: _platform,
      );
      if (isClosed) return;
      if (result.isSuccess) _token = newToken;
    });
  }

  @override
  Future<void> close() async {
    await _tokenRefreshSubscription?.cancel();
    return super.close();
  }
}
