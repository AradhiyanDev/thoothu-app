import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
    required this.createdAt,
    required this.updatedAt,
    this.partnerId,
    this.bio,
    this.isProfileCompleted = false,
  });

  final String id;
  final String username;
  final String? fullName;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? partnerId;
  final String? bio;
  final bool isProfileCompleted;

  /// Checks if required profile fields are satisfied and completed.
  bool get isComplete =>
      isProfileCompleted ||
      (username.trim().isNotEmpty &&
          username.trim() != 'unknown' &&
          fullName != null &&
          fullName!.trim().isNotEmpty);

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
  List<Object?> get props => [
    id,
    username,
    fullName,
    avatarUrl,
    createdAt,
    updatedAt,
    partnerId,
    bio,
    isProfileCompleted,
  ];
}

class ProfileStats extends Equatable {
  const ProfileStats({
    required this.sent,
    required this.received,
    required this.unread,
  });

  const ProfileStats.empty() : sent = 0, received = 0, unread = 0;

  final int sent;
  final int received;
  final int unread;

  @override
  List<Object?> get props => [sent, received, unread];
}
