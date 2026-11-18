import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  final user = AuthUser(
    id: 'user-1',
    email: 'ada@example.com',
    emailConfirmedAt: DateTime(2026, 1, 1),
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    repository = _MockAuthRepository();
  });

  group('SignIn', () {
    test('trims the email and delegates the password unchanged', () async {
      when(
        () => repository.signInWithPassword(
          email: 'ada@example.com',
          password: ' secret ',
        ),
      ).thenAnswer((_) async => Success(user));

      final result = await SignIn(repository)(
        email: '  ada@example.com ',
        password: ' secret ',
      );

      expect(result.dataOrNull, user);
      verify(
        () => repository.signInWithPassword(
          email: 'ada@example.com',
          password: ' secret ',
        ),
      ).called(1);
    });

    test('returns repository failures', () async {
      const failure = AuthFailure('Nope');
      when(
        () => repository.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const FailureResult(failure));

      final result = await SignIn(repository)(
        email: 'ada@example.com',
        password: 'password',
      );

      expect(result.failureOrNull, failure);
    });
  });

  test('SignUp trims the email and full name', () async {
    when(
      () => repository.signUp(
        email: 'ada@example.com',
        password: 'password123',
        fullName: 'Ada Lovelace',
      ),
    ).thenAnswer((_) async => Success(SignUpResult(user: user, hasSession: true)));

    final result = await SignUp(repository)(
      email: ' ada@example.com ',
      password: 'password123',
      fullName: '  Ada Lovelace ',
    );

    expect(result.dataOrNull?.hasSession, isTrue);
    verify(
      () => repository.signUp(
        email: 'ada@example.com',
        password: 'password123',
        fullName: 'Ada Lovelace',
      ),
    ).called(1);
  });

  test('SignInWithGoogle delegates to the repository', () async {
    when(() => repository.signInWithGoogle())
        .thenAnswer((_) async => const Success(null));

    final result = await SignInWithGoogle(repository)();

    expect(result.isSuccess, isTrue);
    verify(() => repository.signInWithGoogle()).called(1);
  });

  test('SignOut delegates to the repository', () async {
    when(() => repository.signOut()).thenAnswer((_) async => const Success(null));

    final result = await SignOut(repository)();

    expect(result.isSuccess, isTrue);
  });

  test('DeleteAccount delegates to the repository', () async {
    when(() => repository.deleteAccount()).thenAnswer((_) async => const Success(null));

    final result = await DeleteAccount(repository)();

    expect(result.isSuccess, isTrue);
    verify(() => repository.deleteAccount()).called(1);
  });

  test('SendPasswordReset trims the email', () async {
    when(
      () => repository.sendPasswordReset('ada@example.com'),
    ).thenAnswer((_) async => const Success(null));

    final result = await SendPasswordReset(repository)(' ada@example.com ');

    expect(result.isSuccess, isTrue);
    verify(() => repository.sendPasswordReset('ada@example.com')).called(1);
  });

  test('VerifySignUpOtp trims both fields', () async {
    when(
      () => repository.verifySignUpOtp(
        email: 'ada@example.com',
        token: '123456',
      ),
    ).thenAnswer((_) async => const Success(null));

    final result = await VerifySignUpOtp(repository)(
      email: ' ada@example.com ',
      token: ' 123456 ',
    );

    expect(result.isSuccess, isTrue);
  });

  test('ResendSignUpOtp trims the email', () async {
    when(
      () => repository.resendSignUpOtp('ada@example.com'),
    ).thenAnswer((_) async => const Success(null));

    expect(
      (await ResendSignUpOtp(repository)(' ada@example.com ')).isSuccess,
      isTrue,
    );
  });
}
