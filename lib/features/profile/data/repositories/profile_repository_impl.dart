import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:thoothu/features/profile/domain/entities/partner_request.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._remoteDataSource);

  final ProfileRemoteDataSource _remoteDataSource;

  @override
  Future<Result<UserProfile?>> getMyProfile() =>
      Result.guard(_remoteDataSource.getMyProfile);

  @override
  Future<Result<UserProfile>> getProfileById(String id) =>
      Result.guard(() => _remoteDataSource.getProfileById(id));

  @override
  Future<Result<UserProfile>> createProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
    String? bio,
  }) => Result.guard(
    () => _remoteDataSource.createProfile(
      username: username,
      fullName: fullName,
      avatarUrl: avatarUrl,
      bio: bio,
    ),
  );

  @override
  Future<Result<UserProfile>> updateProfile({
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
  }) => Result.guard(
    () => _remoteDataSource.updateProfile(
      username: username,
      fullName: fullName,
      avatarUrl: avatarUrl,
      bio: bio,
    ),
  );

  @override
  Future<Result<List<UserProfile>>> searchUsers(
    String query, {
    int limit = 20,
  }) => Result.guard(() => _remoteDataSource.searchUsers(query, limit: limit));

  @override
  Future<Result<bool>> isUsernameAvailable(String username) =>
      Result.guard(() => _remoteDataSource.isUsernameAvailable(username));

  @override
  Future<Result<String>> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileExtension,
  }) => Result.guard(
    () => _remoteDataSource.uploadAvatar(
      userId: userId,
      bytes: bytes,
      fileExtension: fileExtension,
    ),
  );

  @override
  Future<Result<UserProfile?>> getMyPartner() =>
      Result.guard(_remoteDataSource.getMyPartner);

  @override
  Future<Result<String>> createInviteCode() =>
      Result.guard(_remoteDataSource.createInviteCode);

  @override
  Future<Result<String>> redeemInviteCode(String code) =>
      Result.guard(() => _remoteDataSource.redeemInviteCode(code));

  @override
  Future<Result<void>> unlinkPartner() =>
      Result.guard(_remoteDataSource.unlinkPartner);

  @override
  Future<Result<UserProfile?>> getInviteCreatorProfile(String code) =>
      Result.guard(() => _remoteDataSource.getInviteCreatorProfile(code));

  @override
  Future<Result<String>> sendPartnerRequest(String code) =>
      Result.guard(() => _remoteDataSource.sendPartnerRequest(code));

  @override
  Future<Result<List<PartnerRequest>>> getPendingPartnerRequests() =>
      Result.guard(_remoteDataSource.getPendingPartnerRequests);

  @override
  Future<Result<void>> respondPartnerRequest(String requestId, bool accept) =>
      Result.guard(
        () => _remoteDataSource.respondPartnerRequest(requestId, accept),
      );
}
