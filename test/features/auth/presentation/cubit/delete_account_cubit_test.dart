import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/delete_account_cubit.dart';
import 'package:thoothu/features/notifications/presentation/cubit/notification_cubit.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockNotificationCubit extends Mock implements NotificationCubit {}

void main() {
  late _MockAuthRepository repository;
  late _MockNotificationCubit notificationCubit;

  setUp(() {
    repository = _MockAuthRepository();
    notificationCubit = _MockNotificationCubit();
    when(() => notificationCubit.prepareForSignOut())
        .thenAnswer((_) async {});
  });

  DeleteAccountCubit buildCubit() =>
      DeleteAccountCubit(DeleteAccount(repository), notificationCubit);

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'delete account emits submitting then success',
    setUp: () {
      when(() => repository.deleteAccount())
          .thenAnswer((_) async => const Success(null));
    },
    build: buildCubit,
    act: (cubit) => cubit.deleteAccount(),
    expect: () => const [
      DeleteAccountState(status: FormStatus.submitting),
      DeleteAccountState(status: FormStatus.success),
    ],
    verify: (_) {
      verifyInOrder([
        () => notificationCubit.prepareForSignOut(),
        () => repository.deleteAccount(),
      ]);
    },
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'delete account failure emits a friendly error',
    setUp: () {
      when(() => repository.deleteAccount())
          .thenAnswer((_) async => const FailureResult(AuthFailure('Nope')));
    },
    build: buildCubit,
    act: (cubit) => cubit.deleteAccount(),
    expect: () => const [
      DeleteAccountState(status: FormStatus.submitting),
      DeleteAccountState(status: FormStatus.failure, errorMessage: 'Nope'),
    ],
  );

  test('ignores a second delete while one is in flight', () async {
    final completer = Completer<Result<void>>();
    when(() => repository.deleteAccount())
        .thenAnswer((_) => completer.future);

    final cubit = buildCubit();
    final first = cubit.deleteAccount();
    final second = cubit.deleteAccount();

    await Future<void>.delayed(Duration.zero);

    verify(() => repository.deleteAccount()).called(1);

    completer.complete(const Success(null));
    await Future.wait([first, second]);
    await cubit.close();
  });
}
