import 'dart:typed_data';

import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/profile/domain/entities/partner_request.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

abstract interface class ProfileRepository {
  /// Returns `null` when the authenticated user has not created a profile yet.
  Future<Result<UserProfile?>> getMyProfile();

  Future<Result<UserProfile>> getProfileById(String id);

  Future<Result<UserProfile>> createProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
    String? bio,
  });

  Future<Result<UserProfile>> updateProfile({
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
  });

  Future<Result<List<UserProfile>>> searchUsers(String query, {int limit = 20});

  Future<Result<bool>> isUsernameAvailable(String username);

  Future<Result<String>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileExtension,
  });

  Future<Result<UserProfile?>> getMyPartner();

  Future<Result<String>> createInviteCode();

  Future<Result<String>> redeemInviteCode(String code);

  Future<Result<void>> unlinkPartner();

  Future<Result<UserProfile?>> getInviteCreatorProfile(String code);

  Future<Result<String>> sendPartnerRequest(String code);

  Future<Result<List<PartnerRequest>>> getPendingPartnerRequests();

  Future<Result<void>> respondPartnerRequest(String requestId, bool accept);
}
