import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/register_cubit.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  final user = AuthUser(
    id: 'user-1',
    email: 'ada@example.com',
    emailConfirmedAt: null,
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    repository = _MockAuthRepository();
  });

  RegisterCubit buildCubit() => RegisterCubit(
    SignUp(repository),
    SignInWithGoogle(repository),
  );

  blocTest<RegisterCubit, RegisterState>(
    'requires email verification when Supabase issues no session',
    setUp: () {
      when(
        () => repository.signUp(
          email: 'ada@example.com',
          password: 'password123',
          fullName: 'Ada Lovelace',
        ),
      ).thenAnswer(
        (_) async => Success(SignUpResult(user: user, hasSession: false)),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.register(
      fullName: 'Ada Lovelace',
      email: '  ada@example.com ',
      password: 'password123',
    ),
    expect: () => const [
      RegisterState(status: FormStatus.submitting),
      RegisterState(
        status: FormStatus.success,
        email: 'ada@example.com',
        requiresEmailVerification: true,
      ),
    ],
  );

  blocTest<RegisterCubit, RegisterState>(
    'marks the account ready when a session is returned',
    setUp: () {
      when(
        () => repository.signUp(
          email: 'ada@example.com',
          password: 'password123',
          fullName: 'Ada Lovelace',
        ),
      ).thenAnswer(
        (_) async => Success(SignUpResult(user: user, hasSession: true)),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.register(
      fullName: 'Ada Lovelace',
      email: 'ada@example.com',
      password: 'password123',
    ),
    expect: () => const [
      RegisterState(status: FormStatus.submitting),
      RegisterState(
        status: FormStatus.success,
        email: 'ada@example.com',
      ),
    ],
  );

  blocTest<RegisterCubit, RegisterState>(
    'shows repository failures',
    setUp: () {
      when(
        () => repository.signUp(
          email: any(named: 'email'),
          password: any(named: 'password'),
          fullName: any(named: 'fullName'),
        ),
      ).thenAnswer(
        (_) async => const FailureResult(
          ConflictFailure('An account with this email already exists.'),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.register(
      fullName: 'Ada Lovelace',
      email: 'ada@example.com',
      password: 'password123',
    ),
    expect: () => const [
      RegisterState(status: FormStatus.submitting),
      RegisterState(
        status: FormStatus.failure,
        errorMessage: 'An account with this email already exists.',
      ),
    ],
  );
}
