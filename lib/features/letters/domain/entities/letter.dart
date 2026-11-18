import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// The persisted lifecycle of a letter.
///
/// The recipient-facing UI deliberately collapses this to Unread/Read; the
/// sender-facing UI shows Sent, Delivered and Read with the matching
/// timestamps.
enum LetterStatus {
  draft,
  sent,
  delivered,
  opened,
  read;

  static LetterStatus fromDb(String? value) {
    return switch (value) {
      'draft' => LetterStatus.draft,
      'sent' => LetterStatus.sent,
      'opened' => LetterStatus.opened,
      'read' => LetterStatus.read,
      _ => LetterStatus.delivered,
    };
  }

  bool get isDraft => this == LetterStatus.draft;

  bool get isPublished => this != LetterStatus.draft;

  bool get isRead => this == LetterStatus.read;

  bool get wasOpened =>
      this == LetterStatus.read || this == LetterStatus.opened;
}

class LetterParticipant extends Equatable {
  const LetterParticipant({
    required this.id,
    required this.username,
    this.fullName,
    this.avatarUrl,
  });

  final String id;
  final String username;
  final String? fullName;
  final String? avatarUrl;

  String get displayName => (fullName != null && fullName!.trim().isNotEmpty)
      ? fullName!.trim()
      : username;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  @override
  List<Object?> get props => [id, username, fullName, avatarUrl];
}

class LetterAttachment extends Equatable {
  const LetterAttachment({
    required this.id,
    required this.storagePath,
    required this.fileName,
    required this.fileType,
    this.fileSize = 0,
    this.url,
    this.createdAt,
  });

  final String id;
  final String storagePath;
  final String fileName;
  final String fileType;
  final int fileSize;

  /// Short-lived signed URL resolved by the data layer.
  final String? url;
  final DateTime? createdAt;

  bool get isImage => fileType.startsWith('image/');

  LetterAttachment copyWith({String? url}) => LetterAttachment(
    id: id,
    storagePath: storagePath,
    fileName: fileName,
    fileType: fileType,
    fileSize: fileSize,
    url: url ?? this.url,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    storagePath,
    fileName,
    fileType,
    fileSize,
    url,
    createdAt,
  ];
}

/// An attachment selected on-device but not yet uploaded to storage.
class PendingLetterAttachment extends Equatable {
  const PendingLetterAttachment({
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });

  final String fileName;
  final String contentType;
  final Uint8List bytes;

  int get sizeBytes => bytes.lengthInBytes;

  @override
  List<Object?> get props => [fileName, contentType, sizeBytes];
}

class Letter extends Equatable {
  const Letter({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.title,
    required this.content,
    required this.themeId,
    required this.isRead,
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
    this.readAt,
    this.archivedAt,
    this.attachments = const [],
  });

  final String id;
  final String senderId;
  final String recipientId;
  final String title;
  final String content;
  final String themeId;
  final bool isRead;

  /// When set, this letter is a reply to the referenced root letter.
  final String? replyToId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final LetterParticipant? sender;
  final LetterParticipant? recipient;

  final LetterStatus status;
  final String? templateId;
  final DateTime? sentAt;
  final DateTime? deliveredAt;
  final DateTime? openedAt;
  final DateTime? readAt;

  /// The archive timestamp for the viewer who loaded this letter, if any.
  final DateTime? archivedAt;
  final List<LetterAttachment> attachments;

  bool get isReply => replyToId != null;

  bool get isDraft => status.isDraft;

  bool get isUnread => !isRead && status.isPublished;

  bool get isArchived => archivedAt != null;

  bool isSender(String userId) => senderId == userId;

  bool isRecipient(String userId) => recipientId == userId;

  LetterParticipant? otherParty(String userId) =>
      isSender(userId) ? recipient : sender;

  String get preview {
    final singleLine = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (singleLine.length <= 90) return singleLine;
    return '${singleLine.substring(0, 90)}…';
  }

  Letter copyWith({
    String? title,
    String? content,
    bool? isRead,
    LetterStatus? status,
    DateTime? sentAt,
    DateTime? deliveredAt,
    DateTime? openedAt,
    DateTime? readAt,
    DateTime? archivedAt,
    List<LetterAttachment>? attachments,
  }) => Letter(
    id: id,
    senderId: senderId,
    recipientId: recipientId,
    title: title ?? this.title,
    content: content ?? this.content,
    themeId: themeId,
    isRead: isRead ?? this.isRead,
    replyToId: replyToId,
    createdAt: createdAt,
    updatedAt: updatedAt,
    sender: sender,
    recipient: recipient,
    status: status ?? this.status,
    templateId: templateId,
    sentAt: sentAt ?? this.sentAt,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    openedAt: openedAt ?? this.openedAt,
    readAt: readAt ?? this.readAt,
    archivedAt: archivedAt ?? this.archivedAt,
    attachments: attachments ?? this.attachments,
  );

  @override
  List<Object?> get props => [
    id,
    senderId,
    recipientId,
    title,
    content,
    themeId,
    isRead,
    replyToId,
    createdAt,
    updatedAt,
    sender,
    recipient,
    status,
    templateId,
    sentAt,
    deliveredAt,
    openedAt,
    readAt,
    archivedAt,
    attachments,
  ];
}

class LetterThread extends Equatable {
  const LetterThread({required this.root, required this.replies});

  final Letter root;
  final List<Letter> replies;

  List<Letter> get chronological => [root, ...replies];

  Letter? find(String letterId) {
    for (final letter in chronological) {
      if (letter.id == letterId) return letter;
    }
    return null;
  }

  LetterThread replace(Letter updated) => LetterThread(
    root: root.id == updated.id ? updated : root,
    replies: replies
        .map((reply) => reply.id == updated.id ? updated : reply)
        .toList(),
  );

  @override
  List<Object?> get props => [root, replies];
}

class LetterDraft extends Equatable {
  const LetterDraft({
    required this.recipientId,
    required this.recipientUsername,
    required this.recipientDisplayName,
    required this.title,
    required this.content,
    required this.themeId,
    this.recipientAvatarUrl,
    this.replyToId,
    this.draftId,
    this.templateId,
    this.clientToken,
    this.attachments = const [],
  });

  final String recipientId;
  final String recipientUsername;
  final String recipientDisplayName;
  final String? recipientAvatarUrl;
  final String title;
  final String content;
  final String themeId;
  final String? replyToId;

  /// Set when this letter is backed by a saved draft row.
  final String? draftId;
  final String? templateId;

  /// Generated once per compose session so retries cannot create duplicates.
  final String? clientToken;

  /// Already-uploaded photos, carried into the preview for an accurate look.
  final List<LetterAttachment> attachments;

  bool get isReply => replyToId != null;

  LetterDraft copyWith({
    String? recipientId,
    String? recipientUsername,
    String? recipientDisplayName,
    String? recipientAvatarUrl,
    String? title,
    String? content,
    String? themeId,
    String? replyToId,
    String? draftId,
    String? templateId,
    String? clientToken,
    List<LetterAttachment>? attachments,
  }) {
    return LetterDraft(
      recipientId: recipientId ?? this.recipientId,
      recipientUsername: recipientUsername ?? this.recipientUsername,
      recipientDisplayName: recipientDisplayName ?? this.recipientDisplayName,
      recipientAvatarUrl: recipientAvatarUrl ?? this.recipientAvatarUrl,
      title: title ?? this.title,
      content: content ?? this.content,
      themeId: themeId ?? this.themeId,
      replyToId: replyToId ?? this.replyToId,
      draftId: draftId ?? this.draftId,
      templateId: templateId ?? this.templateId,
      clientToken: clientToken ?? this.clientToken,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  List<Object?> get props => [
    recipientId,
    recipientUsername,
    recipientDisplayName,
    recipientAvatarUrl,
    title,
    content,
    themeId,
    replyToId,
    draftId,
    templateId,
    clientToken,
    attachments,
  ];
}

class LetterStats extends Equatable {
  const LetterStats({
    required this.sent,
    required this.received,
    required this.unread,
  });

  const LetterStats.empty() : sent = 0, received = 0, unread = 0;

  final int sent;
  final int received;
  final int unread;

  @override
  List<Object?> get props => [sent, received, unread];
}
