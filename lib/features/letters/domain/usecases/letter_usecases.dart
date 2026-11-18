import 'package:injectable/injectable.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/repositories/letters_repository.dart';

@injectable
class SendLetter {
  const SendLetter(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call(LetterDraft draft) {
    final titleError = Validators.letterTitle(draft.title);
    if (titleError != null) {
      return Future.value(FailureResult(ValidationFailure(titleError)));
    }
    final contentError = Validators.letterContent(draft.content);
    if (contentError != null) {
      return Future.value(FailureResult(ValidationFailure(contentError)));
    }
    if (draft.isReply &&
        (draft.replyToId == null || draft.replyToId!.trim().isEmpty)) {
      return Future.value(
        const FailureResult(
          ValidationFailure('The letter being replied to is missing.'),
        ),
      );
    }
    return _repository.sendLetter(
      draft.copyWith(title: draft.title.trim(), content: draft.content.trim()),
    );
  }
}

@injectable
class ReplyToLetter {
  const ReplyToLetter(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call({
    required Letter original,
    required String title,
    required String content,
    required String themeId,
    required String recipientId,
    required String recipientUsername,
    required String recipientDisplayName,
    String? recipientAvatarUrl,
  }) {
    return _repository.sendLetter(
      LetterDraft(
        recipientId: recipientId,
        recipientUsername: recipientUsername,
        recipientDisplayName: recipientDisplayName,
        recipientAvatarUrl: recipientAvatarUrl,
        title: title,
        content: content,
        themeId: themeId,
        replyToId: original.replyToId ?? original.id,
      ),
    );
  }
}

@injectable
class GetInbox {
  const GetInbox(this._repository);

  final LettersRepository _repository;

  Future<Result<List<Letter>>> call({required int page, int pageSize = 20}) =>
      _repository.fetchInbox(page: page, pageSize: pageSize);
}

@injectable
class GetSentLetters {
  const GetSentLetters(this._repository);

  final LettersRepository _repository;

  Future<Result<List<Letter>>> call({required int page, int pageSize = 20}) =>
      _repository.fetchSent(page: page, pageSize: pageSize);
}

@injectable
class GetLetter {
  const GetLetter(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call(String id) => _repository.getLetter(id);
}

@injectable
class GetLetterThread {
  const GetLetterThread(this._repository);

  final LettersRepository _repository;

  Future<Result<LetterThread>> call(String letterId) =>
      _repository.getThread(letterId);
}

@injectable
class MarkLetterRead {
  const MarkLetterRead(this._repository);

  final LettersRepository _repository;

  Future<Result<void>> call(String letterId) =>
      _repository.markAsRead(letterId);
}

@injectable
class GetLetterStats {
  const GetLetterStats(this._repository);

  final LettersRepository _repository;

  Future<Result<LetterStats>> call() => _repository.getStats();
}

@injectable
class GetUnreadCount {
  const GetUnreadCount(this._repository);

  final LettersRepository _repository;

  Future<Result<int>> call() => _repository.getUnreadCount();
}

@injectable
class GetDrafts {
  const GetDrafts(this._repository);

  final LettersRepository _repository;

  Future<Result<List<Letter>>> call({required int page, int pageSize = 20}) =>
      _repository.fetchDrafts(page: page, pageSize: pageSize);
}

@injectable
class GetArchivedLetters {
  const GetArchivedLetters(this._repository);

  final LettersRepository _repository;

  Future<Result<List<Letter>>> call({required int page, int pageSize = 20}) =>
      _repository.fetchArchived(page: page, pageSize: pageSize);
}

/// Creates or updates a server-side draft without requiring complete content.
@injectable
class SaveLetterDraft {
  const SaveLetterDraft(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call(LetterDraft draft) {
    final title = draft.title.trim();
    final content = draft.content;
    if (title.length > AppConstants.letterTitleMaxLength) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Title must be 100 characters or fewer.'),
        ),
      );
    }
    if (content.length > AppConstants.letterContentMaxLength) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Letters can be at most 10,000 characters.'),
        ),
      );
    }
    return _repository.saveDraft(
      draft.copyWith(title: title, content: content),
    );
  }
}

@injectable
class SendLetterDraft {
  const SendLetterDraft(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call(String draftId) => _repository.sendDraft(draftId);
}

@injectable
class DeleteLetterDraft {
  const DeleteLetterDraft(this._repository);

  final LettersRepository _repository;

  Future<Result<void>> call(String draftId) => _repository.deleteDraft(draftId);
}

@injectable
class OpenLetter {
  const OpenLetter(this._repository);

  final LettersRepository _repository;

  /// Records opened_at and read_at (first values only) and returns the letter.
  Future<Result<Letter>> call(String letterId) =>
      _repository.openLetter(letterId);
}

@injectable
class ArchiveLetter {
  const ArchiveLetter(this._repository);

  final LettersRepository _repository;

  Future<Result<Letter>> call(String letterId, {required bool archived}) =>
      _repository.archiveLetter(letterId, archived: archived);
}

@injectable
class UploadLetterAttachment {
  const UploadLetterAttachment(this._repository);

  final LettersRepository _repository;

  Future<Result<LetterAttachment>> call({
    required String letterId,
    required PendingLetterAttachment attachment,
  }) {
    if (attachment.bytes.isEmpty) {
      return Future.value(
        const FailureResult(
          ValidationFailure('That image could not be read. Try another one.'),
        ),
      );
    }
    if (attachment.sizeBytes > AppConstants.maxLetterAttachmentBytes) {
      return Future.value(
        const FailureResult(
          ValidationFailure(
            'That image is too large. Please choose one under 8 MB.',
          ),
        ),
      );
    }
    return _repository.uploadAttachment(
      letterId: letterId,
      attachment: attachment,
    );
  }
}

@injectable
class RemoveLetterAttachment {
  const RemoveLetterAttachment(this._repository);

  final LettersRepository _repository;

  Future<Result<void>> call(LetterAttachment attachment) =>
      _repository.deleteAttachment(attachment);
}
