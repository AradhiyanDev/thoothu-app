import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockProfileRepository repository;

  final profile = UserProfile(
    id: 'user-1',
    username: 'ada',
    fullName: 'Ada Lovelace',
    avatarUrl: null,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    repository = _MockProfileRepository();
    registerFallbackValue(Uint8List(0));
  });

  test('GetMyProfile delegates and can return null', () async {
    when(
      () => repository.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));

    expect((await GetMyProfile(repository)()).dataOrNull, isNull);
  });

  test('CreateProfile trims and lowercases the username', () async {
    when(
      () => repository.createProfile(
        username: 'ada_lovelace',
        fullName: 'Ada Lovelace',
        avatarUrl: 'https://example.test/avatar.jpg',
      ),
    ).thenAnswer((_) async => Success(profile));

    final result = await CreateProfile(repository)(
      username: '  ADA_Lovelace ',
      fullName: '  Ada Lovelace  ',
      avatarUrl: 'https://example.test/avatar.jpg',
    );

    expect(result.dataOrNull, profile);
  });

  test('UpdateProfile normalises only supplied fields', () async {
    when(
      () => repository.updateProfile(
        username: 'ada_lovelace',
        fullName: 'Ada L.',
        avatarUrl: null,
      ),
    ).thenAnswer((_) async => Success(profile));

    final result = await UpdateProfile(repository)(
      username: ' ADA_Lovelace ',
      fullName: ' Ada L. ',
    );

    expect(result.dataOrNull, profile);
  });

  test('SearchUsers removes @ and normalises the query', () async {
    when(
      () => repository.searchUsers('ada', limit: 10),
    ).thenAnswer((_) async => Success([profile]));

    final result = await SearchUsers(repository)(' @ADA ', limit: 10);

    expect(result.dataOrNull, [profile]);
    verify(() => repository.searchUsers('ada', limit: 10)).called(1);
  });

  test('SearchUsers short-circuits an empty query', () async {
    final result = await SearchUsers(repository)(' @ ');

    expect(result.dataOrNull, isEmpty);
    verifyNever(() => repository.searchUsers(any(), limit: any(named: 'limit')));
  });

  test('IsUsernameAvailable normalises the name', () async {
    when(
      () => repository.isUsernameAvailable('ada'),
    ).thenAnswer((_) async => const Success(true));

    expect((await IsUsernameAvailable(repository)(' ADA ')).dataOrNull, isTrue);
  });

  test('UploadAvatar converts the byte list', () async {
    when(
      () => repository.uploadAvatar(
        userId: 'user-1',
        bytes: any(named: 'bytes'),
        fileExtension: 'png',
      ),
    ).thenAnswer((_) async => const Success('https://example.test/a.png'));

    final result = await UploadAvatar(repository)(
      userId: 'user-1',
      bytes: [1, 2, 3],
      fileExtension: 'png',
    );

    expect(result.dataOrNull, 'https://example.test/a.png');
    final bytes = verify(
      () => repository.uploadAvatar(
        userId: 'user-1',
        bytes: captureAny(named: 'bytes'),
        fileExtension: 'png',
      ),
    ).captured.single as Uint8List;
    expect(bytes, Uint8List.fromList([1, 2, 3]));
  });

  test('profile failures pass through unchanged', () async {
    const failure = ConflictFailure('Username taken');
    when(
      () => repository.createProfile(
        username: 'ada',
        fullName: 'Ada',
        avatarUrl: null,
      ),
    ).thenAnswer((_) async => const FailureResult(failure));

    final result = await CreateProfile(repository)(
      username: 'ada',
      fullName: 'Ada',
    );

    expect(result.failureOrNull, failure);
  });
}
