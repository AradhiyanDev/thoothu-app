import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/repositories/letters_repository.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

class _MockLettersRepository extends Mock implements LettersRepository {}

void main() {
  late _MockLettersRepository repository;

  final letter = Letter(
    id: 'letter-1',
    senderId: 'sender-1',
    recipientId: 'recipient-1',
    title: 'Title',
    content: 'Content',
    themeId: 'classic',
    isRead: false,
    replyToId: null,
    createdAt: DateTime(2026, 1, 1),
  );

  const draft = LetterDraft(
    recipientId: 'recipient-1',
    recipientUsername: 'ada',
    recipientDisplayName: 'Ada Lovelace',
    title: '  A letter  ',
    content: '  Dear Ada,  ',
    themeId: 'romantic',
  );

  setUp(() {
    repository = _MockLettersRepository();
  });

  setUpAll(() {
    registerFallbackValue(draft);
  });

  group('SendLetter', () {
    test('rejects an invalid title without calling the repository', () async {
      final result = await SendLetter(repository)(
        draft.copyWith(title: '   '),
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.sendLetter(any()));
    });

    test('rejects empty content without calling the repository', () async {
      final result = await SendLetter(repository)(
        draft.copyWith(content: '   '),
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.sendLetter(any()));
    });

    test('rejects a reply draft with no reply target', () async {
      final result = await SendLetter(repository)(
        LetterDraft(
          recipientId: 'recipient-1',
          recipientUsername: 'ada',
          recipientDisplayName: 'Ada Lovelace',
          title: 'Re: Hi',
          content: 'Hello',
          themeId: 'classic',
          replyToId: '',
        ),
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.sendLetter(any()));
    });

    test('trims title and content before sending', () async {
      when(() => repository.sendLetter(any())).thenAnswer(
        (_) async => Success(letter),
      );

      final result = await SendLetter(repository)(draft);

      expect(result.dataOrNull, letter);
      final sent = verify(
        () => repository.sendLetter(captureAny()),
      ).captured.single as LetterDraft;
      expect(sent.title, 'A letter');
      expect(sent.content, 'Dear Ada,');
      expect(sent.themeId, 'romantic');
    });
  });

  test('ReplyToLetter always targets the thread root', () async {
    final reply = Letter(
      id: 'reply-1',
      senderId: 'recipient-1',
      recipientId: 'sender-1',
      title: 'Re: Title',
      content: 'Reply',
      themeId: 'vintage',
      isRead: false,
      replyToId: 'root-1',
      createdAt: DateTime(2026, 1, 2),
    );

    when(() => repository.sendLetter(any())).thenAnswer(
      (_) async => Success(reply),
    );

    final result = await ReplyToLetter(repository)(
      original: letter.copyWith(),
      title: 'Re: Title',
      content: 'Reply',
      themeId: 'vintage',
      recipientId: 'sender-1',
      recipientUsername: 'grace',
      recipientDisplayName: 'Grace Hopper',
    );

    expect(result.dataOrNull, reply);
    final sent = verify(
      () => repository.sendLetter(captureAny()),
    ).captured.single as LetterDraft;
    expect(sent.replyToId, 'letter-1');
    expect(sent.recipientId, 'sender-1');
  });

  test('GetInbox forwards pagination', () async {
    when(
      () => repository.fetchInbox(page: 2, pageSize: 10),
    ).thenAnswer((_) async => const Success([]));

    final result = await GetInbox(repository)(page: 2, pageSize: 10);

    expect(result.isSuccess, isTrue);
    verify(() => repository.fetchInbox(page: 2, pageSize: 10)).called(1);
  });

  test('MarkLetterRead forwards the letter id', () async {
    when(
      () => repository.markAsRead('letter-1'),
    ).thenAnswer((_) async => const Success(null));

    expect((await MarkLetterRead(repository)('letter-1')).isSuccess, isTrue);
    verify(() => repository.markAsRead('letter-1')).called(1);
  });
}
