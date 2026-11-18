import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_theme.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/login_cubit.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/pages/login_page.dart';
import 'package:thoothu/features/auth/presentation/pages/sign_in_page.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockAuthRepository repository;
  late _MockProfileRepository profileRepository;
  late StreamController<AuthStateChange> authChanges;
  late LoginCubit cubit;
  late SessionCubit session;

  final user = AuthUser(
    id: 'user-1',
    email: 'ada@example.com',
    emailConfirmedAt: DateTime(2026, 1, 1),
    createdAt: DateTime(2026, 1, 1),
  );

  setUp(() {
    repository = _MockAuthRepository();
    profileRepository = _MockProfileRepository();
    authChanges = StreamController<AuthStateChange>.broadcast();

    when(() => repository.authStateChanges).thenAnswer((_) => authChanges.stream);
    when(() => repository.currentUser).thenReturn(null);

    cubit = LoginCubit(SignIn(repository), SignInWithGoogle(repository));
    session = SessionCubit(
      WatchAuthChanges(repository),
      GetMyProfile(profileRepository),
    );
    getIt.registerSingleton<LoginCubit>(cubit);
  });

  tearDown(() async {
    await session.close();
    await authChanges.close();
    await getIt.reset();
  });

  Future<void> pumpLogin(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.login,
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const LoginPage(),
        ),
        GoRoute(
          path: AppRoutes.signIn,
          builder: (_, _) => const SignInPage(),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) => const Scaffold(),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) => const Scaffold(),
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (_, state) => Text(
            'Check your email: ${state.uri.queryParameters['email']}',
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openEmailForm(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Continue with Email'));
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('validates empty credentials before calling the repository', (
    tester,
  ) async {
    await pumpLogin(tester);
    await openEmailForm(tester);

    await submit(tester);

    expect(find.text('Please enter your email.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
    verifyNever(
      () => repository.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('submits valid credentials and shows the success state', (
    tester,
  ) async {
    when(
      () => repository.signInWithPassword(
        email: 'ada@example.com',
        password: 'password123',
      ),
    ).thenAnswer((_) async => Success(user));

    await pumpLogin(tester);
    await openEmailForm(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ada@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await submit(tester);

    expect(cubit.state.status, FormStatus.success);
    verify(
      () => repository.signInWithPassword(
        email: 'ada@example.com',
        password: 'password123',
      ),
    ).called(1);
  });

  testWidgets('renders a friendly failure from the cubit', (tester) async {
    when(
      () => repository.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer(
      (_) async => const FailureResult(AuthFailure('Wrong password.')),
    );

    await pumpLogin(tester);
    await openEmailForm(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ada@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await submit(tester);

    expect(find.text('Wrong password.'), findsOneWidget);
  });

  testWidgets('offers a verification action for an unconfirmed email', (
    tester,
  ) async {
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

    await pumpLogin(tester);
    await openEmailForm(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ada@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await submit(tester);

    expect(
      find.text('Check your email: ada@example.com'),
      findsOneWidget,
    );
  });

  testWidgets('shows an expired link notice from the session', (tester) async {
    when(
      () => profileRepository.getMyProfile(),
    ).thenAnswer((_) async => const Success(null));
    await session.start();
    await pumpLogin(tester);

    authChanges.add(
      const AuthStateChange(
        event: AuthEvent.authError,
        message: 'That email link is invalid or has expired. Request a new one.',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'That email link is invalid or has expired. Request a new one.',
      ),
      findsOneWidget,
    );
  });
}
