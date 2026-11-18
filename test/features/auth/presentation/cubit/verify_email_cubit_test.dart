import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/verify_email_cubit.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
  });

  VerifyEmailCubit buildCubit() => VerifyEmailCubit(
    VerifySignUpOtp(repository),
    ResendSignUpOtp(repository),
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'verify emits submitting then success',
    setUp: () {
      when(
        () => repository.verifySignUpOtp(
          email: 'ada@example.com',
          token: '123456',
        ),
      ).thenAnswer((_) async => const Success(null));
    },
    build: () => buildCubit()..initWithEmail('ada@example.com'),
    act: (cubit) => cubit.verify('123456'),
    expect: () => const [
      VerifyEmailState(
        email: 'ada@example.com',
        status: FormStatus.submitting,
      ),
      VerifyEmailState(email: 'ada@example.com', status: FormStatus.success),
    ],
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'verify failure surfaces the mapped message',
    setUp: () {
      when(
        () => repository.verifySignUpOtp(
          email: any(named: 'email'),
          token: any(named: 'token'),
        ),
      ).thenAnswer(
        (_) async =>
            const FailureResult(AuthFailure('That code is incorrect.')),
      );
    },
    build: () => buildCubit()..initWithEmail('ada@example.com'),
    act: (cubit) => cubit.verify('000000'),
    expect: () => const [
      VerifyEmailState(
        email: 'ada@example.com',
        status: FormStatus.submitting,
      ),
      VerifyEmailState(
        email: 'ada@example.com',
        status: FormStatus.failure,
        errorMessage: 'That code is incorrect.',
      ),
    ],
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'resend starts a 60 second cooldown and blocks an immediate retry',
    setUp: () {
      when(
        () => repository.resendSignUpOtp('ada@example.com'),
      ).thenAnswer((_) async => const Success(null));
    },
    build: () => buildCubit()..initWithEmail('ada@example.com'),
    act: (cubit) async {
      await cubit.resend();
      await cubit.resend();
    },
    expect: () => const [
      VerifyEmailState(email: 'ada@example.com', isResending: true),
      VerifyEmailState(
        email: 'ada@example.com',
        infoMessage: 'A fresh confirmation link is on its way.',
      ),
      VerifyEmailState(
        email: 'ada@example.com',
        infoMessage: 'A fresh confirmation link is on its way.',
        resendCooldown: 60,
      ),
    ],
    verify: (_) {
      verify(() => repository.resendSignUpOtp('ada@example.com')).called(1);
    },
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'resend failure does not start the cooldown',
    setUp: () {
      when(
        () => repository.resendSignUpOtp(any()),
      ).thenAnswer(
        (_) async =>
            const FailureResult(AuthFailure('Too many attempts already.')),
      );
    },
    build: () => buildCubit()..initWithEmail('ada@example.com'),
    act: (cubit) => cubit.resend(),
    expect: () => const [
      VerifyEmailState(email: 'ada@example.com', isResending: true),
      VerifyEmailState(
        email: 'ada@example.com',
        errorMessage: 'Too many attempts already.',
      ),
    ],
  );

  test('cooldown counts down every second', () async {
    when(
      () => repository.resendSignUpOtp('ada@example.com'),
    ).thenAnswer((_) async => const Success(null));

    final cubit = buildCubit()..initWithEmail('ada@example.com');
    await cubit.resend();
    expect(cubit.state.resendCooldown, 60);

    await Future<void>.delayed(const Duration(milliseconds: 1100));

    expect(cubit.state.resendCooldown, lessThan(60));
    await cubit.close();
  });
}
