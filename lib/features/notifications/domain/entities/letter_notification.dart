import 'package:equatable/equatable.dart';

enum LetterNotificationType {
  letter,
  reply,
  delivered,
  opened,
  partnerRequest,
  partnerConnected,
  partnerUnlinked;

  static LetterNotificationType fromDb(String? value) => switch (value) {
    'reply' => LetterNotificationType.reply,
    'delivered' => LetterNotificationType.delivered,
    'opened' => LetterNotificationType.opened,
    'partner_request' => LetterNotificationType.partnerRequest,
    'partner_connected' => LetterNotificationType.partnerConnected,
    'partner_unlinked' => LetterNotificationType.partnerUnlinked,
    _ => LetterNotificationType.letter,
  };

  String get dbValue => switch (this) {
    LetterNotificationType.letter => 'letter',
    LetterNotificationType.reply => 'reply',
    LetterNotificationType.delivered => 'delivered',
    LetterNotificationType.opened => 'opened',
    LetterNotificationType.partnerRequest => 'partner_request',
    LetterNotificationType.partnerConnected => 'partner_connected',
    LetterNotificationType.partnerUnlinked => 'partner_unlinked',
  };

  bool get isIncoming =>
      this == LetterNotificationType.letter ||
      this == LetterNotificationType.reply;

  bool get isReceipt =>
      this == LetterNotificationType.delivered ||
      this == LetterNotificationType.opened;

  bool get isPartner =>
      this == LetterNotificationType.partnerRequest ||
      this == LetterNotificationType.partnerConnected ||
      this == LetterNotificationType.partnerUnlinked;
}

class LetterNotification extends Equatable {
  const LetterNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.letterId,
  });

  final String id;
  final String userId;
  final String? letterId;
  final LetterNotificationType type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  LetterNotification copyWith({bool? isRead}) => LetterNotification(
    id: id,
    userId: userId,
    letterId: letterId,
    type: type,
    title: title,
    body: body,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    userId,
    letterId,
    type,
    title,
    body,
    isRead,
    createdAt,
  ];
}

class NotificationPreferences extends Equatable {
  const NotificationPreferences({
    this.newLetter = true,
    this.delivery = true,
    this.letterRead = true,
    this.partnerActivity = true,
  });

  final bool newLetter;
  final bool delivery;
  final bool letterRead;
  final bool partnerActivity;

  NotificationPreferences copyWith({
    bool? newLetter,
    bool? delivery,
    bool? letterRead,
    bool? partnerActivity,
  }) => NotificationPreferences(
    newLetter: newLetter ?? this.newLetter,
    delivery: delivery ?? this.delivery,
    letterRead: letterRead ?? this.letterRead,
    partnerActivity: partnerActivity ?? this.partnerActivity,
  );

  @override
  List<Object?> get props => [newLetter, delivery, letterRead, partnerActivity];
}
