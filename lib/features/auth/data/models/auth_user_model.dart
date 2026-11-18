import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';

class AuthUserModel {
  const AuthUserModel({
    required this.id,
    required this.email,
    required this.emailConfirmedAt,
    required this.createdAt,
    this.authProvider,
    this.fullName,
    this.userMetadata,
    this.appMetadata,
  });

  factory AuthUserModel.fromUser(User user) {
    String? provider = user.appMetadata['provider'] as String?;
    if (provider == null || provider.isEmpty) {
      final identities = user.identities;
      if (identities != null && identities.isNotEmpty) {
        provider = identities.first.provider;
      }
    }

    final userMeta = user.userMetadata;
    final fullName = userMeta?['full_name'] as String? ??
        userMeta?['name'] as String?;

    return AuthUserModel(
      id: user.id,
      email: user.email,
      emailConfirmedAt: DateTime.tryParse(user.emailConfirmedAt ?? ''),
      createdAt: DateTime.tryParse(user.createdAt),
      authProvider: provider,
      fullName: fullName,
      userMetadata: userMeta,
      appMetadata: user.appMetadata,
    );
  }

  final String id;
  final String? email;
  final DateTime? emailConfirmedAt;
  final DateTime? createdAt;
  final String? authProvider;
  final String? fullName;
  final Map<String, dynamic>? userMetadata;
  final Map<String, dynamic>? appMetadata;

  AuthUser toEntity() => AuthUser(
    id: id,
    email: email,
    emailConfirmedAt: emailConfirmedAt,
    createdAt: createdAt,
    authProvider: authProvider,
    fullName: fullName,
    userMetadata: userMetadata,
    appMetadata: appMetadata,
  );
}
