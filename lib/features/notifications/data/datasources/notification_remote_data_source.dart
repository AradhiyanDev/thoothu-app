import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/notifications/data/models/letter_notification_model.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';

@injectable
class NotificationRemoteDataSource {
  NotificationRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  String get _userId {
    final id = _supabase.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Please sign in to continue.');
    }
    return id;
  }

  Future<List<LetterNotification>> fetchNotifications({
    required int page,
    int pageSize = 30,
  }) async {
    final from = page * pageSize;
    final rows = await _supabase
        .from(AppConstants.notificationsTable)
        .select(
          'id, user_id, letter_id, type, title, body, is_read, created_at',
        )
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .range(from, from + pageSize - 1);
    return rows
        .map((row) => LetterNotificationModel.fromJson(row).toEntity())
        .toList();
  }

  Future<int> getUnreadCount() async {
    final response = await _supabase.rpc('get_notification_unread_count');
    if (response is int) return response;
    if (response is num) return response.toInt();
    return int.tryParse(response?.toString() ?? '') ?? 0;
  }

  Future<void> markRead(String notificationId) async {
    await _supabase
        .from(AppConstants.notificationsTable)
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', _userId);
  }

  Future<void> markAllRead() async {
    await _supabase
        .from(AppConstants.notificationsTable)
        .update({'is_read': true})
        .eq('user_id', _userId)
        .eq('is_read', false);
  }

  Future<NotificationPreferences> getPreferences() async {
    final row = await _supabase
        .from(AppConstants.profilesTable)
        .select(
          'notify_new_letter, notify_delivery, notify_letter_read, '
          'notify_partner_activity',
        )
        .eq('id', _userId)
        .single();
    return NotificationPreferences(
      newLetter: row['notify_new_letter'] as bool? ?? true,
      delivery: row['notify_delivery'] as bool? ?? true,
      letterRead: row['notify_letter_read'] as bool? ?? true,
      partnerActivity: row['notify_partner_activity'] as bool? ?? true,
    );
  }

  Future<void> updatePreferences(NotificationPreferences preferences) async {
    await _supabase.rpc(
      'update_notification_preferences',
      params: {
        'p_new_letter': preferences.newLetter,
        'p_delivery': preferences.delivery,
        'p_letter_read': preferences.letterRead,
        'p_partner_activity': preferences.partnerActivity,
      },
    );
  }
}
