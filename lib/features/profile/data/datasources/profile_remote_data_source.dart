import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/profile/data/models/user_profile_model.dart';
import 'package:thoothu/features/profile/domain/entities/partner_request.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

@injectable
class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  String get _userId {
    final id = _supabase.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Please sign in to continue.');
    }
    return id;
  }

  Future<UserProfile?> getMyProfile() async {
    final row = await _supabase
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', _userId)
        .maybeSingle();
    if (row == null) return null;
    return UserProfileModel.fromJson(row).toEntity();
  }

  Future<UserProfile?> getInviteCreatorProfile(String code) async {
    final response = await _supabase.rpc(
      'get_invite_creator_profile',
      params: {'p_code': code.trim()},
    );
    final rows = response is List
        ? response
        : (response is Map ? [response] : const []);
    if (rows.isEmpty) return null;
    return UserProfileModel.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    ).toEntity();
  }

  Future<String> sendPartnerRequest(String code) async {
    final response = await _supabase.rpc(
      'send_partner_request',
      params: {'p_code': code.trim()},
    );
    if (response is String) return response;
    if (response is List && response.isNotEmpty) {
      final first = response.first;
      if (first is String) return first;
      if (first is Map) {
        final value = first['send_partner_request'] ?? first['id'];
        if (value is String) return value;
      }
    }
    if (response is Map) {
      final value = response['send_partner_request'] ?? response['id'];
      if (value is String) return value;
    }
    return response?.toString() ?? '';
  }

  Future<List<PartnerRequest>> getPendingPartnerRequests() async {
    final response = await _supabase.rpc('get_pending_partner_requests');
    final rows = response is List ? response : const [];
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      return PartnerRequest(
        id: map['request_id'] as String,
        fromUser: UserProfileModel.fromJson({
          'id': map['from_user_id'],
          'username': map['username'],
          'full_name': map['full_name'],
          'avatar_url': map['avatar_url'],
        }).toEntity(),
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
      );
    }).toList();
  }

  Future<void> respondPartnerRequest(String requestId, bool accept) async {
    await _supabase.rpc(
      'respond_partner_request',
      params: {'p_request_id': requestId, 'p_accept': accept},
    );
  }

  Future<UserProfile?> getMyPartner() async {
    final response = await _supabase.rpc('get_my_partner');
    if (response == null) return null;
    final rows = response is List
        ? response
        : (response is Map ? [response] : const []);
    if (rows.isEmpty) return null;
    return UserProfileModel.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    ).toEntity();
  }

  Future<String> createInviteCode() async {
    final response = await _supabase.rpc('create_invite_code');
    if (response is String) return response;
    if (response is List && response.isNotEmpty) {
      final first = response.first;
      if (first is String) return first;
      if (first is Map) {
        final value = first['create_invite_code'] ?? first['code'];
        if (value is String) return value;
      }
    }
    if (response is Map) {
      final value = response['create_invite_code'] ?? response['code'];
      if (value is String) return value;
    }
    return response?.toString() ?? '';
  }

  Future<void> unlinkPartner() async {
    await _supabase.rpc('unlink_partner');
  }

  Future<String> redeemInviteCode(String code) async {
    final response = await _supabase.rpc(
      'redeem_invite_code',
      params: {'p_code': code.trim()},
    );
    if (response is String) return response;
    if (response is List && response.isNotEmpty) {
      final first = response.first;
      if (first is String) return first;
      if (first is Map) {
        final value = first['redeem_invite_code'] ?? first['partner_id'];
        if (value is String) return value;
      }
    }
    if (response is Map) {
      final value = response['redeem_invite_code'] ?? response['partner_id'];
      if (value is String) return value;
    }
    return response?.toString() ?? '';
  }

  Future<UserProfile> getProfileById(String id) async {
    final row = await _supabase
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', id)
        .single();
    return UserProfileModel.fromJson(row).toEntity();
  }

  Future<UserProfile> createProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
    String? bio,
  }) async {
    final row = await _supabase
        .from(AppConstants.profilesTable)
        .upsert({
          'id': _userId,
          'username': username,
          'full_name': fullName,
          'avatar_url': avatarUrl,
          'bio': bio,
          'is_profile_completed': true,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select()
        .single();
    return UserProfileModel.fromJson(row).toEntity();
  }

  Future<UserProfile> updateProfile({
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
  }) async {
    final changes = <String, dynamic>{
      'username': ?username,
      'full_name': ?fullName,
      'avatar_url': ?avatarUrl,
      'bio': ?bio,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = await _supabase
        .from(AppConstants.profilesTable)
        .update(changes)
        .eq('id', _userId)
        .select()
        .single();
    return UserProfileModel.fromJson(row).toEntity();
  }

  Future<List<UserProfile>> searchUsers(String query, {int limit = 20}) async {
    final sanitized = query.replaceAll(RegExp(r'[%_,()*]'), '').trim();
    if (sanitized.isEmpty) return const [];
    final rows = await _supabase
        .from(AppConstants.profilesTable)
        .select()
        .ilike('username', '%$sanitized%')
        .neq('id', _userId)
        .order('username', ascending: true)
        .limit(limit);
    return rows
        .map((row) => UserProfileModel.fromJson(row).toEntity())
        .toList();
  }

  Future<bool> isUsernameAvailable(String username) async {
    final rows = await _supabase
        .from(AppConstants.profilesTable)
        .select('id')
        .ilike('username', username)
        .limit(1);
    return rows.isEmpty;
  }

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final extension = fileExtension.toLowerCase().replaceAll('.', '');
    if (!AppConstants.avatarExtensions.contains(extension)) {
      throw const ValidationFailure('Please choose a JPG, PNG or WebP image.');
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$userId/avatar_$timestamp.$extension';
    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    await _supabase.storage
        .from(AppConstants.avatarsBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            cacheControl: '31536000',
          ),
        );

    final publicUrl = _supabase.storage
        .from(AppConstants.avatarsBucket)
        .getPublicUrl(path);
    return Uri.parse(
      publicUrl,
    ).replace(queryParameters: {'v': '$timestamp'}).toString();
  }
}
