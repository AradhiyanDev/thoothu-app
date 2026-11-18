import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/features/auth/presentation/cubit/login_cubit.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_components.dart';

// ─────────────────────────────────────────────
// Welcome / Landing Page  (Screen 1 from spec)
// ─────────────────────────────────────────────

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LoginCubit>(),
      child: const _WelcomeScreen(),
    );
  }
}

class _WelcomeScreen extends StatelessWidget {
  const _WelcomeScreen();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final authNotice = context.watch<SessionCubit>().state.authNotice;

    return BlocListener<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F1EA),
        body: Stack(
          children: [
            // ── Full screen layout ──
            Column(
              children: [
                // Top illustration with wavy clip (like onboarding slide 1)
                _IllustrationSection(height: size.height * 0.46),

                // Bottom content area
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                    child: BlocBuilder<LoginCubit, LoginState>(
                      builder: (context, state) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // "Welcome to" italic
                            Text(
                              'Welcome to',
                              style: TextStyle(
                                fontFamily: 'Playfair Display',
                                fontStyle: FontStyle.italic,
                                fontSize: 17,
                                color: AppColors.ink.withValues(alpha: 0.7),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            // THOODHU
                            const Text(
                              'THOODHU',
                              style: TextStyle(
                                fontFamily: 'Playfair Display',
                                fontWeight: FontWeight.w800,
                                fontSize: 30,
                                color: Color(0xFF801D36),
                                letterSpacing: 2.0,
                              ),
                            ),
                            // தூது
                            const Text(
                              'தூது',
                              style: TextStyle(
                                fontFamily: 'Playfair Display',
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                color: Color(0xFF801D36),
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Heart underline decoration
                            const AuthHeartDividerSmall(),
                            const SizedBox(height: 12),
                            // Tagline
                            Text(
                              'A private space to share what matters between you two.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13.5,
                                color: AppColors.muted,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (authNotice != null) ...[
                              _AuthNoticeBanner(
                                message: authNotice,
                                onDismiss: () => context
                                    .read<SessionCubit>()
                                    .clearAuthNotice(),
                              ),
                              const SizedBox(height: 16),
                            ],
                            // ── Continue with Google (filled burgundy) ──
                            _AuthButton(
                              label: 'Continue with Google',
                              icon: const _GoogleColorIcon(),
                              filled: true,
                              isLoading: state.isSubmitting,
                              onPressed: () =>
                                  context.read<LoginCubit>().signInWithGoogle(),
                            ),
                            const SizedBox(height: 12),
                            // ── Continue with Email (outlined) ──
                            _AuthButton(
                              label: 'Continue with Email',
                              icon: const Icon(
                                Icons.mail_outline_rounded,
                                size: 18,
                                color: Color(0xFF801D36),
                              ),
                              filled: false,
                              onPressed: () => context.push(AppRoutes.signIn),
                            ),
                            const SizedBox(height: 20),
                            // Legal text
                            RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11,
                                  color: AppColors.muted,
                                  height: 1.6,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'By continuing, you agree to our\n',
                                  ),
                                  TextSpan(
                                    text: 'Terms',
                                    style: const TextStyle(
                                      decoration: TextDecoration.underline,
                                      color: Color(0xFF801D36),
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => context.push(
                                        AppRoutes.termsAndConditions,
                                      ),
                                  ),
                                  const TextSpan(text: ' & '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: const TextStyle(
                                      decoration: TextDecoration.underline,
                                      color: Color(0xFF801D36),
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => context.push(
                                        AppRoutes.privacyPolicy,
                                      ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),

            // Leaf decorations (bottom corners)
            const Positioned(
              bottom: 0,
              left: 0,
              child: LeafDecoration(position: LeafPosition.bottomLeft),
            ),
            const Positioned(
              bottom: 0,
              right: 0,
              child: LeafDecoration(position: LeafPosition.bottomRight),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Expired / invalid auth link notice
// ─────────────────────────────────────────────

class _AuthNoticeBanner extends StatelessWidget {
  const _AuthNoticeBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF801D36);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEDD5D9)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                color: primary,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            tooltip: 'Dismiss',
            icon: const Icon(Icons.close_rounded, size: 16, color: primary),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Illustration with wavy bottom clip
// ─────────────────────────────────────────────

class _IllustrationSection extends StatelessWidget {
  const _IllustrationSection({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipPath(
        clipper: _WavyBottomClipper(),
        child: Image.asset(
          AppAssets.onboarding1,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
    );
  }
}

class _WavyBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 36);

    const waveCount = 1.5;
    for (var i = 0; i < 100; i++) {
      final t = i / 100.0;
      final x = t * size.width;
      final y = size.height - 36 + math.sin(t * math.pi * 2 * waveCount) * 18;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_WavyBottomClipper old) => false;
}

// ─────────────────────────────────────────────
// Auth Button (filled / outlined)
// ─────────────────────────────────────────────

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final Widget icon;
  final bool filled;
  final VoidCallback onPressed;
  final bool isLoading;

  static const _primary = Color(0xFF801D36);

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(Colors.white),
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                  color: filled ? Colors.white : _primary,
                ),
              ),
            ],
          );

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: filled
          ? ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: _primary.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                side: const BorderSide(color: _primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: child,
            ),
    );
  }
}

class _GoogleColorIcon extends StatelessWidget {
  const _GoogleColorIcon();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/logo/google-icon-logo-svgrepo-com.svg',
      width: 20,
      height: 20,
    );
  }
}
