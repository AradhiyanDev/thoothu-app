import 'package:thoothu/features/home/domain/entities/home_summary.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

class HomeSummaryModel {
  const HomeSummaryModel({
    required this.unreadCount,
    required this.sentCount,
    required this.receivedCount,
    required this.recentReceived,
    required this.recentSent,
  });

  factory HomeSummaryModel.fromJson(Map<String, dynamic> json) {
    return HomeSummaryModel(
      unreadCount: _asInt(json['unread_count']),
      sentCount: _asInt(json['sent_count']),
      receivedCount: _asInt(json['received_count']),
      recentReceived: _asList(
        json['recent_received'],
        LetterDirection.received,
      ),
      recentSent: _asList(json['recent_sent'], LetterDirection.sent),
    );
  }

  final int unreadCount;
  final int sentCount;
  final int receivedCount;
  final List<HomeLetterPreview> recentReceived;
  final List<HomeLetterPreview> recentSent;

  HomeSummary toEntity() => HomeSummary(
    unreadCount: unreadCount,
    sentCount: sentCount,
    receivedCount: receivedCount,
    recentReceived: recentReceived,
    recentSent: recentSent,
  );

  static int _asInt(Object? value) => value is num ? value.toInt() : 0;

  static List<HomeLetterPreview> _asList(
    Object? value,
    LetterDirection direction,
  ) {
    if (value is! List) return const [];
    return value
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => HomeLetterPreview(
            id: item['id'] as String,
            title: item['title'] as String? ?? 'A letter',
            personName: item['person_name'] as String? ?? 'Someone',
            personAvatarUrl: item['person_avatar_url'] as String?,
            createdAt:
                DateTime.tryParse(item['created_at'] as String? ?? '') ??
                DateTime.now(),
            isRead: item['is_read'] as bool? ?? false,
            direction: direction,
            status: LetterStatus.fromDb(item['status'] as String?),
            deliveredAt: DateTime.tryParse(
              item['delivered_at'] as String? ?? '',
            ),
            openedAt: DateTime.tryParse(item['opened_at'] as String? ?? ''),
            readAt: DateTime.tryParse(item['read_at'] as String? ?? ''),
          ),
        )
        .toList();
  }
}
