import 'package:thoothu/features/letters/domain/entities/letter.dart';

class LetterParticipantModel {
  const LetterParticipantModel({
    required this.id,
    required this.username,
    this.fullName,
    this.avatarUrl,
  });

  factory LetterParticipantModel.fromJson(Map<String, dynamic> json) {
    return LetterParticipantModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'unknown',
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  final String id;
  final String username;
  final String? fullName;
  final String? avatarUrl;

  LetterParticipant toEntity() => LetterParticipant(
    id: id,
    username: username,
    fullName: fullName,
    avatarUrl: avatarUrl,
  );
}

class LetterAttachmentModel {
  const LetterAttachmentModel({
    required this.id,
    required this.storagePath,
    required this.fileName,
    required this.fileType,
    this.fileSize = 0,
    this.url,
    this.createdAt,
  });

  factory LetterAttachmentModel.fromJson(Map<String, dynamic> json) {
    return LetterAttachmentModel(
      id: json['id'] as String? ?? '',
      storagePath: json['storage_path'] as String? ?? '',
      fileName: json['file_name'] as String? ?? 'attachment',
      fileType: json['file_type'] as String? ?? 'image/jpeg',
      fileSize: _asInt(json['file_size']),
      url: json['signed_url'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String storagePath;
  final String fileName;
  final String fileType;
  final int fileSize;
  final String? url;
  final DateTime? createdAt;

  LetterAttachment toEntity() => LetterAttachment(
    id: id,
    storagePath: storagePath,
    fileName: fileName,
    fileType: fileType,
    fileSize: fileSize,
    url: url,
    createdAt: createdAt,
  );

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class LetterModel {
  const LetterModel({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.title,
    required this.content,
    required this.themeId,
    required this.isRead,
    this.readAt,
    required this.replyToId,
    required this.createdAt,
    this.updatedAt,
    this.sender,
    this.recipient,
    this.status = LetterStatus.delivered,
    this.templateId,
    this.sentAt,
    this.deliveredAt,
    this.openedAt,
    this.archivedAt,
    this.attachments = const [],
  });

  factory LetterModel.fromJson(Map<String, dynamic> json) {
    final senderJson = json['sender'];
    final recipientJson = json['recipient'];
    final attachmentsJson = json['letter_attachments'];

    return LetterModel(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      recipientId: json['recipient_id'] as String,
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      themeId: json['theme_id'] as String? ?? 'classic',
      isRead: json['is_read'] as bool? ?? false,
      readAt: DateTime.tryParse(json['read_at'] as String? ?? ''),
      replyToId: json['reply_to_id'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      sender: senderJson is Map<String, dynamic>
          ? LetterParticipantModel.fromJson(senderJson)
          : null,
      recipient: recipientJson is Map<String, dynamic>
          ? LetterParticipantModel.fromJson(recipientJson)
          : null,
      status: LetterStatus.fromDb(json['status'] as String?),
      templateId: json['template_id'] as String?,
      sentAt: DateTime.tryParse(json['sent_at'] as String? ?? ''),
      deliveredAt: DateTime.tryParse(json['delivered_at'] as String? ?? ''),
      openedAt: DateTime.tryParse(json['opened_at'] as String? ?? ''),
      archivedAt: DateTime.tryParse(json['archived_at'] as String? ?? ''),
      attachments: attachmentsJson is List
          ? attachmentsJson
                .whereType<Map<String, dynamic>>()
                .map(LetterAttachmentModel.fromJson)
                .map((attachment) => attachment.toEntity())
                .toList()
          : const [],
    );
  }

  final String id;
  final String senderId;
  final String recipientId;
  final String title;
  final String content;
  final String themeId;
  final bool isRead;
  final DateTime? readAt;
  final String? replyToId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final LetterParticipantModel? sender;
  final LetterParticipantModel? recipient;
  final LetterStatus status;
  final String? templateId;
  final DateTime? sentAt;
  final DateTime? deliveredAt;
  final DateTime? openedAt;
  final DateTime? archivedAt;
  final List<LetterAttachment> attachments;

  Letter toEntity() => Letter(
    id: id,
    senderId: senderId,
    recipientId: recipientId,
    title: title,
    content: content,
    themeId: themeId,
    isRead: isRead,
    replyToId: replyToId,
    createdAt: createdAt,
    updatedAt: updatedAt,
    sender: sender?.toEntity(),
    recipient: recipient?.toEntity(),
    status: status,
    templateId: templateId,
    sentAt: sentAt,
    deliveredAt: deliveredAt,
    openedAt: openedAt,
    readAt: readAt,
    archivedAt: archivedAt,
    attachments: attachments,
  );
}
