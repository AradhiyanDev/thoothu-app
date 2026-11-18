import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/data/datasources/letters_remote_data_source.dart';
import 'package:thoothu/features/letters/data/repositories/letters_repository_impl.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

class _MockLettersRemoteDataSource extends Mock
    implements LettersRemoteDataSource {}

void main() {
  late _MockLettersRemoteDataSource remote;
  late LetterEvents events;
  late LettersRepositoryImpl repository;

  final letter = Letter(
    id: 'letter-1',
    senderId: 'sender-1',
    recipientId: 'recipient-1',
    title: 'A letter',
    content: 'Dear you,',
    themeId: 'classic',
    isRead: false,
    replyToId: null,
    createdAt: DateTime(2026, 1, 1),
  );

  const draft = LetterDraft(
    recipientId: 'recipient-1',
    recipientUsername: 'ada',
    recipientDisplayName: 'Ada',
    title: 'A letter',
    content: 'Dear you,',
    themeId: 'classic',
  );

  setUpAll(() {
    registerFallbackValue(draft);
  });

  setUp(() {
    remote = _MockLettersRemoteDataSource();
    events = LetterEvents();
    repository = LettersRepositoryImpl(remote, events);
  });

  tearDown(() => events.dispose());

  test('sendLetter returns the letter and notifies listeners', () async {
    when(() => remote.sendLetter(draft)).thenAnswer((_) async => letter);

    final changes = <void>[];
    final subscription = events.changes.listen(changes.add);

    final result = await repository.sendLetter(draft);
    await Future<void>.delayed(Duration.zero);

    expect(result.dataOrNull, letter);
    expect(changes, hasLength(1));
    await subscription.cancel();
  });

  test('sendLetter maps exceptions and does not notify', () async {
    when(() => remote.sendLetter(draft)).thenThrow(
      const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      ),
    );

    final changes = <void>[];
    final subscription = events.changes.listen(changes.add);

    final result = await repository.sendLetter(draft);
    await Future<void>.delayed(Duration.zero);

    expect(result.failureOrNull, isA<PermissionFailure>());
    expect(changes, isEmpty);
    await subscription.cancel();
  });

  test('fetchInbox forwards pagination and failures', () async {
    when(
      () => remote.fetchInbox(page: 1, pageSize: 20),
    ).thenAnswer((_) async => [letter]);

    final success = await repository.fetchInbox(page: 1);
    expect(success.dataOrNull, [letter]);

    when(
      () => remote.fetchInbox(page: 2, pageSize: 20),
    ).thenThrow(const SocketException('offline'));

    final failure = await repository.fetchInbox(page: 2);
    expect(failure.failureOrNull, isA<NetworkFailure>());
  });

  test('getThread delegates to the data source', () async {
    final thread = LetterThread(root: letter, replies: const []);
    when(() => remote.getThread('letter-1')).thenAnswer((_) async => thread);

    expect((await repository.getThread('letter-1')).dataOrNull, thread);
  });

  test('markAsRead notifies listeners only on success', () async {
    when(() => remote.markAsRead('letter-1')).thenAnswer((_) async {});

    final changes = <void>[];
    final subscription = events.changes.listen(changes.add);

    final success = await repository.markAsRead('letter-1');
    await Future<void>.delayed(Duration.zero);

    expect(success.isSuccess, isTrue);
    expect(changes, hasLength(1));

    when(() => remote.markAsRead('letter-2')).thenThrow(
      const PostgrestException(message: 'Letter not found', code: 'P0002'),
    );

    final failure = await repository.markAsRead('letter-2');
    await Future<void>.delayed(Duration.zero);

    expect(failure.isFailure, isTrue);
    expect(changes, hasLength(1));
    await subscription.cancel();
  });

  test('getStats and getUnreadCount are guarded', () async {
    const stats = LetterStats(sent: 2, received: 3, unread: 1);
    when(() => remote.getStats()).thenAnswer((_) async => stats);
    when(() => remote.getUnreadCount()).thenAnswer((_) async => 1);

    expect((await repository.getStats()).dataOrNull, stats);
    expect((await repository.getUnreadCount()).dataOrNull, 1);
  });
}
