import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/profile/domain/entities/partner_request.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';

@injectable
class GetMyProfile {
  const GetMyProfile(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile?>> call() => _repository.getMyProfile();
}

@injectable
class GetProfileById {
  const GetProfileById(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile>> call(String id) => _repository.getProfileById(id);
}

@injectable
class CreateProfile {
  const CreateProfile(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile>> call({
    required String username,
    required String fullName,
    String? avatarUrl,
    String? bio,
  }) => _repository.createProfile(
    username: username.trim().toLowerCase(),
    fullName: fullName.trim(),
    avatarUrl: avatarUrl,
    bio: bio?.trim(),
  );
}

@injectable
class UpdateProfile {
  const UpdateProfile(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile>> call({
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
  }) => _repository.updateProfile(
    username: username?.trim().toLowerCase(),
    fullName: fullName?.trim(),
    avatarUrl: avatarUrl,
    bio: bio?.trim(),
  );
}

@injectable
class SearchUsers {
  const SearchUsers(this._repository);

  final ProfileRepository _repository;

  Future<Result<List<UserProfile>>> call(String query, {int limit = 20}) {
    final trimmed = query.trim().toLowerCase().replaceAll('@', '');
    if (trimmed.isEmpty) return Future.value(const Success([]));
    return _repository.searchUsers(trimmed, limit: limit);
  }
}

@injectable
class IsUsernameAvailable {
  const IsUsernameAvailable(this._repository);

  final ProfileRepository _repository;

  Future<Result<bool>> call(String username) =>
      _repository.isUsernameAvailable(username.trim().toLowerCase());
}

@injectable
class UploadAvatar {
  const UploadAvatar(this._repository);

  final ProfileRepository _repository;

  Future<Result<String>> call({
    required String userId,
    required List<int> bytes,
    required String fileExtension,
  }) => _repository.uploadAvatar(
    userId: userId,
    bytes: Uint8List.fromList(bytes),
    fileExtension: fileExtension,
  );
}

@injectable
class GetMyPartner {
  const GetMyPartner(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile?>> call() => _repository.getMyPartner();
}

@injectable
class CreateInviteCode {
  const CreateInviteCode(this._repository);

  final ProfileRepository _repository;

  Future<Result<String>> call() => _repository.createInviteCode();
}

@injectable
class RedeemInviteCode {
  const RedeemInviteCode(this._repository);

  final ProfileRepository _repository;

  Future<Result<String>> call(String code) =>
      _repository.redeemInviteCode(code.trim());
}

@injectable
class UnlinkPartner {
  const UnlinkPartner(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call() => _repository.unlinkPartner();
}

@injectable
class GetInviteCreatorProfile {
  const GetInviteCreatorProfile(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserProfile?>> call(String code) =>
      _repository.getInviteCreatorProfile(code.trim());
}

@injectable
class SendPartnerRequest {
  const SendPartnerRequest(this._repository);

  final ProfileRepository _repository;

  Future<Result<String>> call(String code) =>
      _repository.sendPartnerRequest(code.trim());
}

@injectable
class GetPendingPartnerRequests {
  const GetPendingPartnerRequests(this._repository);

  final ProfileRepository _repository;

  Future<Result<List<PartnerRequest>>> call() =>
      _repository.getPendingPartnerRequests();
}

@injectable
class RespondPartnerRequest {
  const RespondPartnerRequest(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call(String requestId, bool accept) =>
      _repository.respondPartnerRequest(requestId, accept);
}
