import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_empty_state.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/pages/auth_callback_page.dart';
import 'package:thoothu/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:thoothu/features/auth/presentation/pages/login_page.dart';
import 'package:thoothu/features/auth/presentation/pages/onboarding_page.dart';
import 'package:thoothu/features/auth/presentation/pages/register_page.dart';
import 'package:thoothu/features/auth/presentation/pages/sign_in_page.dart';
import 'package:thoothu/features/auth/presentation/pages/reset_password_page.dart';
import 'package:thoothu/features/auth/presentation/pages/splash_page.dart';
import 'package:thoothu/features/auth/presentation/pages/verify_email_page.dart';
import 'package:thoothu/features/home/presentation/pages/home_page.dart';
import 'package:thoothu/features/legal/presentation/pages/privacy_policy_page.dart';
import 'package:thoothu/features/legal/presentation/pages/terms_and_conditions_page.dart';

import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/letter_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/pages/letter_compose_screen.dart';
import 'package:thoothu/features/letters/presentation/pages/letter_notifications_screen.dart';
import 'package:thoothu/features/letters/presentation/pages/letter_preview_screen.dart';
import 'package:thoothu/features/letters/presentation/pages/letter_reading_screen.dart';
import 'package:thoothu/features/letters/presentation/pages/letters_screen.dart';
import 'package:thoothu/features/letters/presentation/pages/reply_page.dart';
import 'package:thoothu/features/letters/presentation/pages/sent_letter_details_screen.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/presentation/pages/connect_partner_page.dart';
import 'package:thoothu/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:thoothu/features/profile/presentation/pages/invite_code_page.dart';
import 'package:thoothu/features/profile/presentation/pages/partner_requests_page.dart';
import 'package:thoothu/features/profile/presentation/pages/profile_page.dart';
import 'package:thoothu/features/profile/presentation/pages/profile_setup_page.dart';
import 'package:thoothu/features/profile/presentation/pages/public_profile_page.dart';
import 'package:thoothu/features/profile/presentation/pages/user_search_page.dart';
import 'package:thoothu/features/shell/presentation/pages/main_shell.dart';

/// Builds the router once and keeps it in sync with [SessionCubit].
abstract final class AppRouter {
  static GoRouter create(SessionCubit session) {
    final refresh = _SessionRefresh(session);
    return GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: refresh,
      debugLogDiagnostics: false,
      redirect: (context, state) => _redirect(session.state, state),
      routes: [
        GoRoute(path: '/', redirect: (context, state) => AppRoutes.splash),
        GoRoute(
          path: AppRoutes.splash,
          pageBuilder: (context, state) => _fadePage(state, const SplashPage()),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          pageBuilder: (context, state) =>
              _fadePage(state, const OnboardingPage()),
        ),
        GoRoute(
          path: AppRoutes.login,
          pageBuilder: (context, state) => _fadePage(state, const LoginPage()),
        ),
        GoRoute(
          path: AppRoutes.signIn,
          pageBuilder: (context, state) =>
              _slidePage(state, const SignInPage()),
        ),
        GoRoute(
          path: AppRoutes.register,
          pageBuilder: (context, state) =>
              _fadePage(state, const RegisterPage()),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          pageBuilder: (context, state) =>
              _fadePage(state, const ForgotPasswordPage()),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          pageBuilder: (context, state) =>
              _fadePage(state, const ResetPasswordPage()),
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          pageBuilder: (context, state) => _fadePage(
            state,
            VerifyEmailPage(email: state.uri.queryParameters['email'] ?? ''),
          ),
        ),
        GoRoute(
          path: AppRoutes.authCallback,
          pageBuilder: (context, state) =>
              _fadePage(state, const AuthCallbackPage()),
        ),
        GoRoute(
          path: AppRoutes.setupProfile,
          pageBuilder: (context, state) =>
              _fadePage(state, const ProfileSetupPage()),
        ),
        GoRoute(
          path: AppRoutes.completeProfile,
          pageBuilder: (context, state) =>
              _fadePage(state, const ProfileSetupPage()),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: HomePage(
                      requestId: state.uri.queryParameters['requestId'],
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.letters,
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: LettersScreen(
                      initialMode: _letterMode(
                        state.uri.queryParameters['tab'],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.partnerRequests,
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: PartnerRequestsPage(
                      requestId: state.uri.queryParameters['requestId'],
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(child: ProfilePage()),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.inbox,
          redirect: (context, state) => AppRoutes.lettersTab('received'),
        ),
        GoRoute(
          path: AppRoutes.sent,
          redirect: (context, state) => AppRoutes.lettersTab('sent'),
        ),
        GoRoute(
          path: AppRoutes.write,
          pageBuilder: (context, state) {
            final extra = state.extra;
            return _slidePage(
              state,
              LetterComposeScreen(
                draftId: state.uri.queryParameters['draftId'],
                initialRecipient: extra is UserProfile ? extra : null,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.writePreview,
          pageBuilder: (context, state) {
            final draft = state.extra;
            if (draft is! LetterDraft) {
              return _fadePage(state, const _MissingDraftPage());
            }
            return _slidePage(state, LetterPreviewScreen(draft: draft));
          },
        ),
        GoRoute(
          path: AppRoutes.privacyPolicy,
          pageBuilder: (context, state) =>
              _slidePage(state, const PrivacyPolicyPage()),
        ),
        GoRoute(
          path: AppRoutes.termsAndConditions,
          pageBuilder: (context, state) =>
              _slidePage(state, const TermsAndConditionsPage()),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          pageBuilder: (context, state) =>
              _slidePage(state, const LetterNotificationsScreen()),
        ),
        GoRoute(
          path: '/letters/:id/sent',
          pageBuilder: (context, state) => _slidePage(
            state,
            SentLetterDetailsScreen(letterId: state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/letters/:id',
          pageBuilder: (context, state) => _slidePage(
            state,
            LetterReadingScreen(letterId: state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/letters/:id/reply',
          pageBuilder: (context, state) {
            final original = state.extra;
            if (original is! Letter) {
              return _fadePage(
                state,
                LetterReadingScreen(letterId: state.pathParameters['id']!),
              );
            }
            return _slidePage(state, ReplyPage(original: original));
          },
        ),
        GoRoute(
          path: AppRoutes.search,
          pageBuilder: (context, state) =>
              _slidePage(state, const UserSearchPage()),
        ),
        GoRoute(
          path: '/users/:id',
          pageBuilder: (context, state) => _slidePage(
            state,
            PublicProfilePage(userId: state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          pageBuilder: (context, state) =>
              _slidePage(state, const EditProfilePage()),
        ),
        GoRoute(
          path: AppRoutes.connectPartner,
          pageBuilder: (context, state) =>
              _slidePage(state, const ConnectPartnerPage()),
        ),
        GoRoute(
          path: AppRoutes.inviteCode,
          pageBuilder: (context, state) =>
              _fadePage(state, const InviteCodePage()),
        ),
      ],
      errorBuilder: (context, state) => _RouteNotFoundPage(
        message: state.error?.toString() ?? 'This page does not exist.',
      ),
    );
  }

  static LetterListMode _letterMode(String? tab) {
    return switch (tab) {
      'sent' => LetterListMode.sent,
      'drafts' => LetterListMode.drafts,
      'archive' || 'archived' => LetterListMode.archived,
      _ => LetterListMode.received,
    };
  }

  static String? _redirect(SessionState session, GoRouterState state) {
    final location = state.matchedLocation;

    // Legal pages are always viewable (guests and authenticated users).
    if (location == AppRoutes.privacyPolicy ||
        location == AppRoutes.termsAndConditions) {
      return null;
    }

    // During loading / session restoration, hold on splash or allow deep-link auth-callback
    if (session.isLoading) {
      if (location == AppRoutes.authCallback) return null;
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    }

    if (session.status == SessionStatus.error) {
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    }

    // Password recovery takes highest precedence
    if (session.isPasswordRecovery && session.user != null) {
      return location == AppRoutes.resetPassword
          ? null
          : AppRoutes.resetPassword;
    }

    switch (session.status) {
      case SessionStatus.unauthenticated:
        if (session.authNotice != null) {
          return location == AppRoutes.login ? null : AppRoutes.login;
        }
        if (location == AppRoutes.splash) return AppRoutes.onboarding;
        if (AppRoutes.isGuestRoute(location)) return null;
        return AppRoutes.onboarding;

      case SessionStatus.emailVerificationPending:
        if (location == AppRoutes.verifyEmail ||
            location == AppRoutes.login ||
            location == AppRoutes.signIn ||
            location == AppRoutes.register) {
          return null;
        }
        return AppRoutes.verifyEmail;

      case SessionStatus.profileIncomplete:
        if (location == AppRoutes.setupProfile ||
            location == AppRoutes.completeProfile) {
          return null;
        }
        return AppRoutes.completeProfile;

      case SessionStatus.authenticated:
        if (location == AppRoutes.privacyPolicy ||
            location == AppRoutes.termsAndConditions) {
          return null;
        }
        final isEntry =
            location == '/' ||
            location == AppRoutes.splash ||
            location == AppRoutes.setupProfile ||
            location == AppRoutes.completeProfile ||
            location == AppRoutes.verifyEmail ||
            location == AppRoutes.authCallback ||
            AppRoutes.isGuestRoute(location);
        return isEntry ? AppRoutes.home : null;

      case SessionStatus.initial:
      case SessionStatus.loading:
      case SessionStatus.error:
        return location == AppRoutes.splash ? null : AppRoutes.splash;
    }
  }

  static CustomTransitionPage<void> _fadePage(
    GoRouterState state,
    Widget child, {
    Duration duration = const Duration(milliseconds: 260),
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static CustomTransitionPage<void> _slidePage(
    GoRouterState state,
    Widget child,
  ) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }
}

/// Forwards session changes to GoRouter so redirects re-run immediately.
class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(SessionCubit session) {
    _subscription = session.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<SessionState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class _MissingDraftPage extends StatelessWidget {
  const _MissingDraftPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview')),
      body: Center(
        child: AppEmptyState(
          icon: Icons.drafts_outlined,
          title: 'This draft has floated away',
          message: 'Write your letter again — your words are worth repeating.',
          actionLabel: 'Start writing',
          onAction: () => context.go(AppRoutes.write),
        ),
      ),
    );
  }
}

class _RouteNotFoundPage extends StatelessWidget {
  const _RouteNotFoundPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppEmptyState(
                icon: Icons.explore_off_outlined,
                title: 'This path leads nowhere',
                message: message,
              ),
              AppButton(
                label: 'Return home',
                variant: AppButtonVariant.secondary,
                expand: false,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
