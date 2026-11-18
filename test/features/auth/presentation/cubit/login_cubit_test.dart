import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/login_cubit.dart';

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

  LoginCubit buildCubit() => LoginCubit(
    SignIn(repository),
    SignInWithGoogle(repository),
  );

  blocTest<LoginCubit, LoginState>(
    'email sign in emits submitting then success',
    setUp: () {
      when(
        () => repository.signInWithPassword(
          email: 'ada@example.com',
          password: 'password123',
        ),
      ).thenAnswer((_) async => Success(user));
    },
    build: buildCubit,
    act: (cubit) => cubit.signIn(
      email: 'ada@example.com',
      password: 'password123',
    ),
    expect: () => const [
      LoginState(status: FormStatus.submitting),
      LoginState(status: FormStatus.success),
    ],
    verify: (_) {
      verify(
        () => repository.signInWithPassword(
          email: 'ada@example.com',
          password: 'password123',
        ),
      ).called(1);
    },
  );

  blocTest<LoginCubit, LoginState>(
    'email sign in failure emits a friendly error',
    setUp: () {
      when(
        () => repository.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const FailureResult(AuthFailure('Wrong password')));
    },
    build: buildCubit,
    act: (cubit) => cubit.signIn(
      email: 'ada@example.com',
      password: 'wrong',
    ),
    expect: () => const [
      LoginState(status: FormStatus.submitting),
      LoginState(status: FormStatus.failure, errorMessage: 'Wrong password'),
    ],
  );

  blocTest<LoginCubit, LoginState>(
    'unverified email exposes the address for verification',
    setUp: () {
      when(
        () => repository.signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const FailureResult(
          AuthFailure(
            'Please verify your email address first.',
            'email_not_confirmed',
          ),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.signIn(
      email: 'ada@example.com',
      password: 'password123',
    ),
    expect: () => const [
      LoginState(status: FormStatus.submitting),
      LoginState(
        status: FormStatus.failure,
        errorMessage: 'Please verify your email address first.',
        errorCode: 'email_not_confirmed',
        unverifiedEmail: 'ada@example.com',
      ),
    ],
  );

  blocTest<LoginCubit, LoginState>(
    'Google sign in follows the same lifecycle',
    setUp: () {
      when(() => repository.signInWithGoogle())
          .thenAnswer((_) async => const Success(null));
    },
    build: buildCubit,
    act: (cubit) => cubit.signInWithGoogle(),
    expect: () => const [
      LoginState(status: FormStatus.submitting),
      LoginState(status: FormStatus.success),
    ],
  );

  test('clearError resets only failure states', () async {
    when(
      () => repository.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => const FailureResult(AuthFailure('Nope')));

    final cubit = buildCubit();
    await cubit.signIn(email: 'a@b.com', password: 'password');
    expect(cubit.state.status, FormStatus.failure);

    cubit.clearError();
    expect(cubit.state, const LoginState());
    await cubit.close();
  });

  test('ignores a second submit while one is in flight', () async {
    final completer = Completer<Result<AuthUser>>();
    when(
      () => repository.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => completer.future);

    final cubit = buildCubit();
    final first = cubit.signIn(email: 'a@b.com', password: 'password');
    final second = cubit.signIn(email: 'a@b.com', password: 'password');

    verify(
      () => repository.signInWithPassword(
        email: 'a@b.com',
        password: 'password',
      ),
    ).called(1);

    completer.complete(Success(user));
    await Future.wait([first, second]);
    await cubit.close();
  });
}
