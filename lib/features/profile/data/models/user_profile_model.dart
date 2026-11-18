import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.username,
    this.fullName,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
    this.partnerId,
    this.bio,
    this.isProfileCompleted = false,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'unknown',
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      partnerId: json['partner_id'] as String?,
      bio: json['bio'] as String?,
      isProfileCompleted: (json['is_profile_completed'] as bool?) ?? false,
    );
  }

  final String id;
  final String username;
  final String? fullName;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? partnerId;
  final String? bio;
  final bool isProfileCompleted;

  UserProfile toEntity() => UserProfile(
    id: id,
    username: username,
    fullName: fullName,
    avatarUrl: avatarUrl,
    createdAt: createdAt,
    updatedAt: updatedAt,
    partnerId: partnerId,
    bio: bio,
    isProfileCompleted: isProfileCompleted,
  );
}
