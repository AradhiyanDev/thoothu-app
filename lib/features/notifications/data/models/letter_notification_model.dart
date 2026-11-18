import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';

class LetterNotificationModel {
  const LetterNotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.letterId,
  });

  factory LetterNotificationModel.fromJson(Map<String, dynamic> json) {
    return LetterNotificationModel(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? '',
      letterId: json['letter_id'] as String?,
      type: json['type'] as String? ?? 'letter',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String userId;
  final String? letterId;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  LetterNotification toEntity() => LetterNotification(
    id: id,
    userId: userId,
    letterId: letterId,
    type: LetterNotificationType.fromDb(type),
    title: title,
    body: body,
    isRead: isRead,
    createdAt: createdAt,
  );
}
