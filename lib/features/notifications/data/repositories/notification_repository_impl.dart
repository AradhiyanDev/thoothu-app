import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/notifications/data/datasources/device_token_remote_data_source.dart';
import 'package:thoothu/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';
import 'package:thoothu/features/notifications/domain/repositories/notification_repository.dart';

@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._remoteDataSource, this._notificationRemote);

  final DeviceTokenRemoteDataSource _remoteDataSource;
  final NotificationRemoteDataSource _notificationRemote;

  @override
  Future<Result<void>> registerDeviceToken({
    required String token,
    required String platform,
  }) => Result.guard(
    () =>
        _remoteDataSource.registerDeviceToken(token: token, platform: platform),
  );

  @override
  Future<Result<void>> removeDeviceToken(String token) =>
      Result.guard(() => _remoteDataSource.removeDeviceToken(token));

  @override
  Future<Result<List<LetterNotification>>> fetchNotifications({
    required int page,
    int pageSize = 30,
  }) => Result.guard(
    () =>
        _notificationRemote.fetchNotifications(page: page, pageSize: pageSize),
  );

  @override
  Future<Result<int>> getUnreadCount() =>
      Result.guard(_notificationRemote.getUnreadCount);

  @override
  Future<Result<void>> markNotificationRead(String notificationId) =>
      Result.guard(() => _notificationRemote.markRead(notificationId));

  @override
  Future<Result<void>> markAllNotificationsRead() =>
      Result.guard(_notificationRemote.markAllRead);

  @override
  Future<Result<NotificationPreferences>> getPreferences() =>
      Result.guard(_notificationRemote.getPreferences);

  @override
  Future<Result<void>> updatePreferences(NotificationPreferences preferences) =>
      Result.guard(() => _notificationRemote.updatePreferences(preferences));
}
