import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:thoothu/features/auth/domain/entities/auth_user.dart';
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart';
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/pages/splash_page.dart';
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  const screen = Size(390, 844);
  const safeAreaPadding = EdgeInsets.only(top: 47, bottom: 34);

  late _MockAuthRepository auth;
  late _MockProfileRepository profiles;
  late StreamController<AuthStateChange> changes;
  late SessionCubit session;

  setUp(() {
    auth = _MockAuthRepository();
    profiles = _MockProfileRepository();
    changes = StreamController<AuthStateChange>.broadcast();

    when(() => auth.authStateChanges).thenAnswer((_) => changes.stream);
    when(() => auth.currentUser).thenReturn(null);

    session = SessionCubit(WatchAuthChanges(auth), GetMyProfile(profiles));
  });

  tearDown(() async {
    await session.close();
    await changes.close();
  });

  Future<void> pumpSplash(WidgetTester tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: screen, padding: safeAreaPadding),
          child: BlocProvider.value(
            value: session,
            child: const SplashPage(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('centres the brand lockup on the full screen', (tester) async {
    await pumpSplash(tester);

    final brandCentre = tester.getCenter(
      find.byKey(const Key('splash-brand')),
    );

    // The notch/home-indicator insets are asymmetric, but the brand should
    // sit on the screen centre, not the safe-area centre.
    expect(brandCentre.dx, moreOrLessEquals(screen.width / 2, epsilon: 0.5));
    expect(brandCentre.dy, moreOrLessEquals(screen.height / 2, epsilon: 0.5));
  });

  testWidgets('anchors the loader near the bottom of the safe area',
      (tester) async {
    await pumpSplash(tester);

    final loaderCentre = tester.getCenter(
      find.byType(CircularProgressIndicator),
    );

    expect(loaderCentre.dx, moreOrLessEquals(screen.width / 2, epsilon: 0.5));
    expect(
      loaderCentre.dy,
      moreOrLessEquals(
        screen.height - safeAreaPadding.bottom - 48 - 11,
        epsilon: 0.5,
      ),
    );
  });
}
