import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';
import 'package:thoothu/features/notifications/domain/repositories/notification_repository.dart';

@injectable
class RegisterDeviceToken {
  const RegisterDeviceToken(this._repository);

  final NotificationRepository _repository;

  Future<Result<void>> call({
    required String token,
    required String platform,
  }) => _repository.registerDeviceToken(token: token, platform: platform);
}

@injectable
class RemoveDeviceToken {
  const RemoveDeviceToken(this._repository);

  final NotificationRepository _repository;

  Future<Result<void>> call(String token) =>
      _repository.removeDeviceToken(token);
}

@injectable
class GetLetterNotifications {
  const GetLetterNotifications(this._repository);

  final NotificationRepository _repository;

  Future<Result<List<LetterNotification>>> call({
    required int page,
    int pageSize = 30,
  }) => _repository.fetchNotifications(page: page, pageSize: pageSize);
}

@injectable
class GetNotificationUnreadCount {
  const GetNotificationUnreadCount(this._repository);

  final NotificationRepository _repository;

  Future<Result<int>> call() => _repository.getUnreadCount();
}

@injectable
class MarkNotificationRead {
  const MarkNotificationRead(this._repository);

  final NotificationRepository _repository;

  Future<Result<void>> call(String notificationId) =>
      _repository.markNotificationRead(notificationId);
}

@injectable
class MarkAllNotificationsRead {
  const MarkAllNotificationsRead(this._repository);

  final NotificationRepository _repository;

  Future<Result<void>> call() => _repository.markAllNotificationsRead();
}

@injectable
class GetNotificationPreferences {
  const GetNotificationPreferences(this._repository);

  final NotificationRepository _repository;

  Future<Result<NotificationPreferences>> call() =>
      _repository.getPreferences();
}

@injectable
class UpdateNotificationPreferences {
  const UpdateNotificationPreferences(this._repository);

  final NotificationRepository _repository;

  Future<Result<void>> call(NotificationPreferences preferences) =>
      _repository.updatePreferences(preferences);
}
