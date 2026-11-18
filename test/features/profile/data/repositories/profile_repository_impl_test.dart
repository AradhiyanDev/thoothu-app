import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:thoothu/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

class _MockProfileRemoteDataSource extends Mock
    implements ProfileRemoteDataSource {}

void main() {
  late _MockProfileRemoteDataSource remote;
  late ProfileRepositoryImpl repository;

  final profile = UserProfile(
    id: 'user-1',
    username: 'ada',
    fullName: 'Ada Lovelace',
    avatarUrl: null,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    remote = _MockProfileRemoteDataSource();
    repository = ProfileRepositoryImpl(remote);
  });

  test('getMyProfile can return a missing profile', () async {
    when(() => remote.getMyProfile()).thenAnswer((_) async => null);

    final result = await repository.getMyProfile();

    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull, isNull);
  });

  test('createProfile maps unique constraints to conflicts', () async {
    when(
      () => remote.createProfile(
        username: 'ada',
        fullName: 'Ada',
        avatarUrl: null,
      ),
    ).thenThrow(
      const PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
        details: 'Key (username)=(ada) already exists.',
      ),
    );

    final result = await repository.createProfile(
      username: 'ada',
      fullName: 'Ada',
    );

    expect(result.failureOrNull, isA<ConflictFailure>());
    expect(
      result.failureOrNull?.message,
      'That username is already taken. Try another one.',
    );
  });

  test('updateProfile passes nullable fields through', () async {
    when(
      () => remote.updateProfile(
        username: 'ada',
        fullName: null,
        avatarUrl: 'https://example.test/a.png',
      ),
    ).thenAnswer((_) async => profile);

    final result = await repository.updateProfile(
      username: 'ada',
      avatarUrl: 'https://example.test/a.png',
    );

    expect(result.dataOrNull, profile);
  });

  test('uploadAvatar passes bytes and extension', () async {
    when(
      () => remote.uploadAvatar(
        userId: 'user-1',
        bytes: any(named: 'bytes'),
        fileExtension: 'webp',
      ),
    ).thenAnswer((_) async => 'https://example.test/a.webp');

    final result = await repository.uploadAvatar(
      userId: 'user-1',
      bytes: Uint8List.fromList([1, 2]),
      fileExtension: 'webp',
    );

    expect(result.dataOrNull, 'https://example.test/a.webp');
  });

  test('storage failures become server failures', () async {
    when(
      () => remote.uploadAvatar(
        userId: 'user-1',
        bytes: any(named: 'bytes'),
        fileExtension: 'png',
      ),
    ).thenThrow(const StorageException('Upload failed'));

    final result = await repository.uploadAvatar(
      userId: 'user-1',
      bytes: Uint8List.fromList([1]),
      fileExtension: 'png',
    );

    expect(result.failureOrNull, isA<ServerFailure>());
  });
}
