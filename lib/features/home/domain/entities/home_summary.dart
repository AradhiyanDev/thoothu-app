import 'package:equatable/equatable.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

enum LetterDirection { received, sent }

class HomeLetterPreview extends Equatable {
  const HomeLetterPreview({
    required this.id,
    required this.title,
    required this.personName,
    required this.personAvatarUrl,
    required this.createdAt,
    required this.isRead,
    required this.direction,
    this.status = LetterStatus.delivered,
    this.deliveredAt,
    this.openedAt,
    this.readAt,
  });

  final String id;
  final String title;
  final String personName;
  final String? personAvatarUrl;
  final DateTime createdAt;
  final bool isRead;
  final LetterDirection direction;
  final LetterStatus status;
  final DateTime? deliveredAt;
  final DateTime? openedAt;
  final DateTime? readAt;

  bool get isReceived => direction == LetterDirection.received;

  bool get isUnread => isReceived && !isRead && status.isPublished;

  String get statusLabel {
    if (isReceived) return isRead ? 'Read' : 'Unread';
    return switch (status) {
      LetterStatus.draft => 'Draft',
      LetterStatus.read => 'Read',
      LetterStatus.opened => 'Opened',
      LetterStatus.delivered => deliveredAt == null ? 'Sending…' : 'Delivered',
      LetterStatus.sent => 'Sent',
    };
  }

  @override
  List<Object?> get props => [
    id,
    title,
    personName,
    personAvatarUrl,
    createdAt,
    isRead,
    direction,
    status,
    deliveredAt,
    openedAt,
    readAt,
  ];
}

class HomeSummary extends Equatable {
  const HomeSummary({
    required this.unreadCount,
    required this.sentCount,
    required this.receivedCount,
    required this.recentReceived,
    required this.recentSent,
  });

  const HomeSummary.empty()
    : unreadCount = 0,
      sentCount = 0,
      receivedCount = 0,
      recentReceived = const [],
      recentSent = const [];

  final int unreadCount;
  final int sentCount;
  final int receivedCount;
  final List<HomeLetterPreview> recentReceived;
  final List<HomeLetterPreview> recentSent;

  /// Received and sent letters merged into one newest-first activity feed.
  List<HomeLetterPreview> get recentActivity {
    final merged = [...recentReceived, ...recentSent]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  @override
  List<Object?> get props => [
    unreadCount,
    sentCount,
    receivedCount,
    recentReceived,
    recentSent,
  ];
}
