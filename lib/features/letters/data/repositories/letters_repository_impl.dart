import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/data/datasources/letters_remote_data_source.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/repositories/letters_repository.dart';

@LazySingleton(as: LettersRepository)
class LettersRepositoryImpl implements LettersRepository {
  LettersRepositoryImpl(this._remoteDataSource, this._letterEvents);

  final LettersRemoteDataSource _remoteDataSource;
  final LetterEvents _letterEvents;

  @override
  Future<Result<Letter>> sendLetter(LetterDraft draft) async {
    final result = await Result.guard(
      () => _remoteDataSource.sendLetter(draft),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<List<Letter>>> fetchInbox({
    required int page,
    int pageSize = 20,
  }) => Result.guard(
    () => _remoteDataSource.fetchInbox(page: page, pageSize: pageSize),
  );

  @override
  Future<Result<List<Letter>>> fetchSent({
    required int page,
    int pageSize = 20,
  }) => Result.guard(
    () => _remoteDataSource.fetchSent(page: page, pageSize: pageSize),
  );

  @override
  Future<Result<List<Letter>>> fetchDrafts({
    required int page,
    int pageSize = 20,
  }) => Result.guard(
    () => _remoteDataSource.fetchDrafts(page: page, pageSize: pageSize),
  );

  @override
  Future<Result<List<Letter>>> fetchArchived({
    required int page,
    int pageSize = 20,
  }) => Result.guard(
    () => _remoteDataSource.fetchArchived(page: page, pageSize: pageSize),
  );

  @override
  Future<Result<Letter>> getLetter(String id) =>
      Result.guard(() => _remoteDataSource.getLetter(id));

  @override
  Future<Result<LetterThread>> getThread(String letterId) =>
      Result.guard(() => _remoteDataSource.getThread(letterId));

  @override
  Future<Result<Letter>> saveDraft(LetterDraft draft) async {
    final result = await Result.guard(() => _remoteDataSource.saveDraft(draft));
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<Letter>> sendDraft(String draftId) async {
    final result = await Result.guard(
      () => _remoteDataSource.sendDraft(draftId),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<void>> deleteDraft(String letterId) async {
    final result = await Result.guard(
      () => _remoteDataSource.deleteDraft(letterId),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<Letter>> openLetter(String letterId) async {
    final result = await Result.guard(
      () => _remoteDataSource.openLetter(letterId),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<Letter>> archiveLetter(
    String letterId, {
    required bool archived,
  }) async {
    final result = await Result.guard(
      () => _remoteDataSource.archiveLetter(letterId, archived: archived),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<LetterAttachment>> uploadAttachment({
    required String letterId,
    required PendingLetterAttachment attachment,
  }) => Result.guard(
    () => _remoteDataSource.uploadAttachment(
      letterId: letterId,
      attachment: attachment,
    ),
  );

  @override
  Future<Result<void>> deleteAttachment(LetterAttachment attachment) =>
      Result.guard(() => _remoteDataSource.deleteAttachment(attachment));

  @override
  Future<Result<void>> markAsRead(String letterId) async {
    final result = await Result.guard(
      () => _remoteDataSource.markAsRead(letterId),
    );
    if (result.isSuccess) _letterEvents.notifyChanged();
    return result;
  }

  @override
  Future<Result<LetterStats>> getStats() =>
      Result.guard(_remoteDataSource.getStats);

  @override
  Future<Result<int>> getUnreadCount() =>
      Result.guard(_remoteDataSource.getUnreadCount);
}
