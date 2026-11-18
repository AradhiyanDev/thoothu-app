import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';

abstract interface class NotificationRepository {
  Future<Result<void>> registerDeviceToken({
    required String token,
    required String platform,
  });

  Future<Result<void>> removeDeviceToken(String token);

  Future<Result<List<LetterNotification>>> fetchNotifications({
    required int page,
    int pageSize = 30,
  });

  Future<Result<int>> getUnreadCount();

  Future<Result<void>> markNotificationRead(String notificationId);

  Future<Result<void>> markAllNotificationsRead();

  Future<Result<NotificationPreferences>> getPreferences();

  Future<Result<void>> updatePreferences(NotificationPreferences preferences);
}
