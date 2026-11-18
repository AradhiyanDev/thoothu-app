import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Top-Right: Vintage Postal Stamp / Postmark cancellation mark.
          // Inset from the real status-bar height instead of a fixed value
          // so it never slides under a notch.
          Positioned(
            top: media.padding.top + 16,
            right: 20,
            child: const IgnorePointer(
              child: Opacity(
                opacity: 0.35,
                child: CustomPaint(
                  size: Size(110, 60),
                  painter: _PostalPostmarkPainter(),
                ),
              ),
            ),
          ),

          // Bottom-Left: Vintage envelope with red heart wax seal.
          // The artwork is landscape, so use its own aspect ratio and pin it
          // to the corner rather than centering it inside a 220x220 square.

          // Centre: Dove Logo & "THOODHU தூது" branding.
          // Centred on the full screen (not the safe-area box) so the lockup
          // stays visually centred on every device.
          Positioned.fill(
            child: BlocBuilder<SessionCubit, SessionState>(
              builder: (context, state) {
                if (state.status == SessionStatus.error) {
                  return SafeArea(
                    child: Center(
                      child: AppErrorView(
                        title: 'We could not reach your letters',
                        message:
                            state.errorMessage ??
                            'Please check your connection and try again.',
                        onRetry: () => context.read<SessionCubit>().retry(),
                      ),
                    ),
                  );
                }

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const Center(
                      child: _SplashBranding(key: Key('splash-brand')),
                    ),

                    // Loader is anchored near the bottom so it does not pull
                    // the brand lockup away from the optical centre.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: media.padding.bottom + 48,
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: AppColors.burgundy,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBranding extends StatelessWidget {
  const _SplashBranding({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dove carrying letter line art logo
            SizedBox(
              width: 92,
              height: 92,
              child: Image.asset(
                AppAssets.appLogo,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.mail_outline_rounded,
                  size: 56,
                  color: AppColors.burgundy,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // THOODHU in serif typography
            const Text(
              'THOODHU',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: 3.5,
                color: AppColors.burgundy,
              ),
            ),
            const SizedBox(height: 4),

            // தூது in Tamil calligraphy
            const Text(
              'தூது',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: AppColors.burgundy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints the vintage postal cancellation stamp mark in the top-right
class _PostalPostmarkPainter extends CustomPainter {
  const _PostalPostmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6B4232)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    // Draw concentric circles
    canvas.drawCircle(const Offset(30, 30), 26, paint);
    canvas.drawCircle(const Offset(30, 30), 20, paint);

    // Draw wavy cancellation lines
    final wavePath = Path();
    for (int i = 0; i < 3; i++) {
      final y = 18.0 + (i * 12);
      wavePath.reset();
      wavePath.moveTo(60, y);
      wavePath.quadraticBezierTo(72, y - 5, 84, y);
      wavePath.quadraticBezierTo(96, y + 5, 108, y);
      canvas.drawPath(wavePath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
