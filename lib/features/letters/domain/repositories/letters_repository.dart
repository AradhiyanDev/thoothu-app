import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

abstract interface class LettersRepository {
  Future<Result<Letter>> sendLetter(LetterDraft draft);

  Future<Result<List<Letter>>> fetchInbox({
    required int page,
    int pageSize = 20,
  });

  Future<Result<List<Letter>>> fetchSent({
    required int page,
    int pageSize = 20,
  });

  Future<Result<List<Letter>>> fetchDrafts({
    required int page,
    int pageSize = 20,
  });

  Future<Result<List<Letter>>> fetchArchived({
    required int page,
    int pageSize = 20,
  });

  Future<Result<Letter>> getLetter(String id);

  Future<Result<LetterThread>> getThread(String letterId);

  /// Creates or updates a server-side draft.
  Future<Result<Letter>> saveDraft(LetterDraft draft);

  /// Sends an already-saved draft. Idempotent on the server.
  Future<Result<Letter>> sendDraft(String draftId);

  Future<Result<void>> deleteDraft(String letterId);

  /// Atomically records opened_at + read_at and returns the refreshed letter.
  Future<Result<Letter>> openLetter(String letterId);

  Future<Result<Letter>> archiveLetter(
    String letterId, {
    required bool archived,
  });

  Future<Result<LetterAttachment>> uploadAttachment({
    required String letterId,
    required PendingLetterAttachment attachment,
  });

  Future<Result<void>> deleteAttachment(LetterAttachment attachment);

  /// Legacy read entry point; delegates to [openLetter] behaviour.
  Future<Result<void>> markAsRead(String letterId);

  Future<Result<LetterStats>> getStats();

  Future<Result<int>> getUnreadCount();
}
