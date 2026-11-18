import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/error/failures.dart';

@injectable
class DeviceTokenRemoteDataSource {
  DeviceTokenRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    if (_supabase.auth.currentUser == null) {
      throw const AuthFailure('Please sign in to continue.');
    }
    await _supabase.rpc(
      'register_device_token',
      params: {'p_fcm_token': token, 'p_platform': platform},
    );
  }

  Future<void> removeDeviceToken(String token) async {
    if (_supabase.auth.currentUser == null) return;
    await _supabase.rpc('remove_device_token', params: {'p_fcm_token': token});
  }
}
