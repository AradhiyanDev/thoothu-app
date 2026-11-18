import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockAuthRepository auth;
  late _MockProfileRepository profiles;
  late StreamController<AuthStateChange> changes;
  late SessionCubit cubit;

  final user = AuthUser(
    id: 'user-1',
    email: 'ada@example.com',
    emailConfirmedAt: DateTime(2026, 1, 1),
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    auth = _MockAuthRepository();
    profiles = _MockProfileRepository();
    changes = StreamController<AuthStateChange>.broadcast();

    when(() => auth.authStateChanges).thenAnswer((_) => changes.stream);
    when(() => auth.currentUser).thenReturn(null);

    cubit = SessionCubit(WatchAuthChanges(auth), GetMyProfile(profiles));
  });

  tearDown(() async {
    await cubit.close();
    await changes.close();
  });

  test('password recovery events set the recovery flag', () async {
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await cubit.start();

    changes.add(
      AuthStateChange(event: AuthEvent.passwordRecovery, user: user),
    );
    await pumpEventQueue();

    expect(cubit.state.isPasswordRecovery, isTrue);
    expect(cubit.state.status, SessionStatus.profileIncomplete);
    expect(cubit.state.user, user);
  });

  test('user updates do not clear the recovery flag', () async {
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await cubit.start();

    changes.add(
      AuthStateChange(event: AuthEvent.passwordRecovery, user: user),
    );
    await pumpEventQueue();

    changes.add(AuthStateChange(event: AuthEvent.userUpdated, user: user));
    await pumpEventQueue();

    expect(cubit.state.isPasswordRecovery, isTrue);
  });

  test('token refreshes do not clear the recovery flag', () async {
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await cubit.start();

    changes.add(
      AuthStateChange(event: AuthEvent.passwordRecovery, user: user),
    );
    await pumpEventQueue();

    changes.add(AuthStateChange(event: AuthEvent.tokenRefreshed, user: user));
    await pumpEventQueue();

    expect(cubit.state.isPasswordRecovery, isTrue);
  });

  test('expired links without a session produce a login notice', () async {
    await cubit.start();

    changes.add(
      const AuthStateChange(
        event: AuthEvent.authError,
        message: 'That email link is invalid or has expired.',
      ),
    );
    await pumpEventQueue();

    expect(cubit.state.status, SessionStatus.unauthenticated);
    expect(
      cubit.state.authNotice,
      'That email link is invalid or has expired.',
    );
  });

  test('expired links keep an existing session untouched', () async {
    when(() => auth.currentUser).thenReturn(user);
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await cubit.start();

    changes.add(
      const AuthStateChange(
        event: AuthEvent.authError,
        message: 'That email link is invalid or has expired.',
      ),
    );
    await pumpEventQueue();

    expect(cubit.state.status, SessionStatus.profileIncomplete);
    expect(cubit.state.user, user);
    expect(
      cubit.state.authNotice,
      'That email link is invalid or has expired.',
    );
  });

  test('signed out clears the user and profile', () async {
    when(() => auth.currentUser).thenReturn(user);
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await cubit.start();
    expect(cubit.state.user, user);

    changes.add(const AuthStateChange(event: AuthEvent.signedOut));
    await pumpEventQueue();

    expect(cubit.state.status, SessionStatus.unauthenticated);
    expect(cubit.state.user, isNull);
    expect(cubit.state.profile, isNull);
    expect(cubit.state.isPasswordRecovery, isFalse);
  });

  test('clearAuthNotice removes the sign-in notice', () async {
    await cubit.start();
    changes.add(
      const AuthStateChange(
        event: AuthEvent.authError,
        message: 'Expired link.',
      ),
    );
    await pumpEventQueue();
    expect(cubit.state.authNotice, 'Expired link.');

    cubit.clearAuthNotice();

    expect(cubit.state.authNotice, isNull);
  });
}
