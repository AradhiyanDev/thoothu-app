import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/letters/data/models/letter_model.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:uuid/uuid.dart';

@injectable
class LettersRemoteDataSource {
  LettersRemoteDataSource(this._supabase);

  final SupabaseClient _supabase;

  static const _letterSelect =
      'id, sender_id, recipient_id, title, content, theme_id, is_read, '
      'read_at, reply_to_id, created_at, updated_at, status, template_id, '
      'sent_at, delivered_at, opened_at, sender_archived_at, '
      'recipient_archived_at, '
      'sender:profiles!letters_sender_id_fkey(id, username, full_name, avatar_url), '
      'recipient:profiles!letters_recipient_id_fkey(id, username, full_name, avatar_url), '
      'letter_attachments(id, storage_path, file_name, file_type, file_size, created_at)';

  static const _attachmentBucket = 'letter-attachments';
  static const _signedUrlSeconds = 3600;

  String get _userId {
    final id = _supabase.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Please sign in to continue.');
    }
    return id;
  }

  // ---------------------------------------------------------------------------
  // Sending and drafts
  // ---------------------------------------------------------------------------

  Future<Letter> sendLetter(LetterDraft draft) async {
    final row = await _supabase.rpc(
      'send_letter_now',
      params: {
        'p_recipient_id': draft.recipientId,
        'p_title': draft.title,
        'p_content': draft.content,
        'p_theme_id': draft.themeId,
        'p_template_id': draft.templateId,
        'p_reply_to_id': draft.replyToId,
        'p_client_token': draft.clientToken,
      },
    );
    return _letterById(_idOf(row));
  }

  Future<Letter> saveDraft(LetterDraft draft) async {
    final row = await _supabase.rpc(
      'save_letter_draft',
      params: {
        'p_recipient_id': draft.recipientId,
        'p_title': draft.title,
        'p_content': draft.content,
        'p_theme_id': draft.themeId,
        'p_template_id': draft.templateId,
        'p_draft_id': draft.draftId,
      },
    );
    return _letterById(_idOf(row));
  }

  Future<Letter> sendDraft(String draftId) async {
    final row = await _supabase.rpc(
      'send_letter_draft',
      params: {'p_letter_id': draftId},
    );
    return _letterById(_idOf(row));
  }

  Future<void> deleteDraft(String letterId) async {
    await _supabase.rpc(
      'delete_letter_draft',
      params: {'p_letter_id': letterId},
    );
  }

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  Future<List<Letter>> fetchInbox({
    required int page,
    int pageSize = 20,
  }) async {
    final from = page * pageSize;
    final rows = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .eq('recipient_id', _userId)
        .neq('status', 'draft')
        .isFilter('recipient_archived_at', null)
        .order('created_at', ascending: false)
        .range(from, from + pageSize - 1);
    return _hydrate(rows);
  }

  Future<List<Letter>> fetchSent({required int page, int pageSize = 20}) async {
    final from = page * pageSize;
    final rows = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .eq('sender_id', _userId)
        .neq('status', 'draft')
        .isFilter('sender_archived_at', null)
        .order('created_at', ascending: false)
        .range(from, from + pageSize - 1);
    return _hydrate(rows);
  }

  Future<List<Letter>> fetchDrafts({
    required int page,
    int pageSize = 20,
  }) async {
    final from = page * pageSize;
    final rows = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .eq('sender_id', _userId)
        .eq('status', 'draft')
        .order('updated_at', ascending: false)
        .range(from, from + pageSize - 1);
    return _hydrate(rows);
  }

  Future<List<Letter>> fetchArchived({
    required int page,
    int pageSize = 20,
  }) async {
    final from = page * pageSize;
    final userId = _userId;
    final rows = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .or(
          'and(recipient_id.eq.$userId,recipient_archived_at.not.is.null),'
          'and(sender_id.eq.$userId,sender_archived_at.not.is.null)',
        )
        .neq('status', 'draft')
        .order('created_at', ascending: false)
        .range(from, from + pageSize - 1);
    return _hydrate(rows);
  }

  Future<Letter> getLetter(String id) => _letterById(id);

  Future<LetterThread> getThread(String letterId) async {
    final target = await getLetter(letterId);
    final rootId = target.replyToId ?? target.id;
    final root = target.id == rootId ? target : await getLetter(rootId);
    final replyRows = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .eq('reply_to_id', rootId)
        .neq('status', 'draft')
        .order('created_at', ascending: true);
    final replies = await _hydrate(replyRows);
    return LetterThread(root: root, replies: replies);
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  Future<Letter> openLetter(String letterId) async {
    final row = await _supabase.rpc(
      'open_letter',
      params: {'p_letter_id': letterId},
    );
    return _letterById(_idOf(row));
  }

  Future<Letter> archiveLetter(
    String letterId, {
    required bool archived,
  }) async {
    final row = await _supabase.rpc(
      'set_letter_archived',
      params: {'p_letter_id': letterId, 'p_archived': archived},
    );
    return _letterById(_idOf(row));
  }

  /// Legacy read entry point kept for older screens and tests.
  Future<void> markAsRead(String letterId) async {
    await _supabase.rpc('mark_letter_read', params: {'p_letter_id': letterId});
  }

  // ---------------------------------------------------------------------------
  // Attachments
  // ---------------------------------------------------------------------------

  Future<LetterAttachment> uploadAttachment({
    required String letterId,
    required PendingLetterAttachment attachment,
  }) async {
    final extension = _extensionFor(
      attachment.fileName,
      attachment.contentType,
    );
    final storagePath = '$letterId/${const Uuid().v4()}.$extension';

    await _supabase.storage
        .from(_attachmentBucket)
        .uploadBinary(
          storagePath,
          attachment.bytes,
          fileOptions: FileOptions(contentType: attachment.contentType),
        );

    try {
      final row = await _supabase
          .from('letter_attachments')
          .insert({
            'letter_id': letterId,
            'storage_path': storagePath,
            'file_name': attachment.fileName,
            'file_type': attachment.contentType,
            'file_size': attachment.sizeBytes,
          })
          .select(
            'id, storage_path, file_name, file_type, file_size, created_at',
          )
          .single();

      final url = await _signedUrl(storagePath);
      return LetterAttachmentModel.fromJson({
        ...row,
        'signed_url': url,
      }).toEntity();
    } catch (_) {
      // Do not leave an orphaned object behind when the metadata insert fails.
      await _supabase.storage
          .from(_attachmentBucket)
          .remove([storagePath])
          .catchError((_) => const <FileObject>[]);
      rethrow;
    }
  }

  Future<void> deleteAttachment(LetterAttachment attachment) async {
    await _supabase.from('letter_attachments').delete().eq('id', attachment.id);
    try {
      await _supabase.storage.from(_attachmentBucket).remove([
        attachment.storagePath,
      ]);
    } on StorageException {
      // The row is already gone. A stale object is harmless and can be cleaned
      // up by maintenance if storage is temporarily unavailable.
    }
  }

  // ---------------------------------------------------------------------------
  // Stats
  // ---------------------------------------------------------------------------

  Future<LetterStats> getStats() async {
    final response = await _supabase.rpc('get_letter_stats');
    final map = response is Map<String, dynamic>
        ? response
        : Map<String, dynamic>.from(response as Map);
    int read(Object? value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return LetterStats(
      sent: read(map['sent']),
      received: read(map['received']),
      unread: read(map['unread']),
    );
  }

  Future<int> getUnreadCount() async {
    final response = await _supabase
        .from(AppConstants.lettersTable)
        .select('id')
        .eq('recipient_id', _userId)
        .neq('status', 'draft')
        .eq('is_read', false)
        .isFilter('recipient_archived_at', null)
        .count(CountOption.exact);
    return response.count;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Future<Letter> _letterById(String id) async {
    final row = await _supabase
        .from(AppConstants.lettersTable)
        .select(_letterSelect)
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw NotFoundFailure('Letter $id not found after send.');
    }
    final letters = await _hydrate([row]);
    if (letters.isEmpty) {
      throw const NotFoundFailure('We could not find that letter.');
    }
    return letters.first;
  }

  String _idOf(Object? row) {
    Map<String, dynamic>? map;
    if (row is Map<String, dynamic>) {
      map = row;
    } else if (row is Map) {
      map = Map<String, dynamic>.from(row);
    } else if (row is String) {
      try {
        final decoded = jsonDecode(row);
        if (decoded is Map) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        map = null;
      }
    }
    if (map != null) {
      final id = map['id'];
      if (id is String && id.isNotEmpty) return id;
    }
    throw const NotFoundFailure('We could not find that letter.');
  }

  Future<List<Letter>> _hydrate(List<Map<String, dynamic>> rows) async {
    final paths = <String>{};
    for (final row in rows) {
      final attachments = row['letter_attachments'];
      if (attachments is List) {
        for (final attachment in attachments) {
          if (attachment is Map) {
            final path = attachment['storage_path'];
            if (path is String && path.isNotEmpty) paths.add(path);
          }
        }
      }
    }

    final urls = await _signedUrls(paths);
    final userId = _supabase.auth.currentUser?.id;

    return rows.map((row) {
      final copy = Map<String, dynamic>.from(row);

      final attachments = row['letter_attachments'];
      if (attachments is List) {
        copy['letter_attachments'] = attachments.map((attachment) {
          if (attachment is! Map) return attachment;
          final mapped = Map<String, dynamic>.from(attachment);
          final path = mapped['storage_path'];
          if (path is String) mapped['signed_url'] = urls[path];
          return mapped;
        }).toList();
      }

      // Archive state is per participant, so expose the viewer's own value as
      // `archived_at` for the model.
      if (row['recipient_id'] == userId) {
        copy['archived_at'] = row['recipient_archived_at'];
      } else if (row['sender_id'] == userId) {
        copy['archived_at'] = row['sender_archived_at'];
      }

      return LetterModel.fromJson(copy).toEntity();
    }).toList();
  }

  Future<Map<String, String>> _signedUrls(Set<String> paths) async {
    if (paths.isEmpty) return const {};
    try {
      final results = await _supabase.storage
          .from(_attachmentBucket)
          .createSignedUrlsResult(paths.toList(), _signedUrlSeconds);
      return {
        for (final result in results)
          if (result is SignedUrlSuccess) result.path: result.signedUrl,
      };
    } on StorageException {
      // A letter should still be readable if its attachment previews cannot be
      // signed (for example while offline). The detail view retries on demand.
      return const {};
    }
  }

  Future<String?> _signedUrl(String path) async {
    final urls = await _signedUrls({path});
    return urls[path];
  }

  String _extensionFor(String fileName, String contentType) {
    final fromName = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (AppConstants.letterAttachmentExtensions.contains(fromName)) {
      return fromName == 'jpeg' ? 'jpg' : fromName;
    }
    return switch (contentType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
  }
}
