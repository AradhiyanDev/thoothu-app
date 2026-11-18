import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_loader.dart';

/// Screen displayed when returning via OAuth or email confirmation deep links
/// (e.g. `thoothu://auth-callback`).
///
/// Gives visual feedback while the PKCE exchange completes and GoRouter redirects.
class AuthCallbackPage extends StatelessWidget {
  const AuthCallbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F1EA),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE7E9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF801D36).withValues(alpha: 0.2),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const AppLoader(size: 32),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Connecting...',
                  style: TextStyle(
                    fontFamily: 'Playfair Display',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF801D36),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Verifying your heartfelt connection. Just a moment...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
