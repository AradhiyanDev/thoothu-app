import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

class PartnerRequest {
  const PartnerRequest({
    required this.id,
    required this.fromUser,
    required this.createdAt,
  });

  final String id;
  final UserProfile fromUser;
  final DateTime? createdAt;
}
