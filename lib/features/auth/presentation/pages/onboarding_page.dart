import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  void _onNext() {
    if (_currentIndex < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeInOutCubic,
      );
    } else {
      final session = context.read<SessionCubit>().state;
      if (session.status == SessionStatus.authenticated) {
        context.go(AppRoutes.home);
      } else {
        context.go(AppRoutes.login);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    const parchmentColor = Color(0xFFF7EFE6);
    const primaryBurgundy = Color(0xFF7B1E34);
    const titleColor = Color(0xFF4A1521);
    const subtitleColor = Color(0xFF6E565B);

    return Scaffold(
      backgroundColor: parchmentColor,
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
              },
              children: [
                // Slide 1: Write. Send. Feel.
                _buildSlide(
                  slideIndex: 0,
                  imagePath: AppAssets.onboarding1,
                  title: 'Write. Send. Feel.',
                  subtitle:
                      'A private space to share\nheartfelt letters with your\nspecial one.',
                  screenHeight: screenHeight,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                  imageAlignment: Alignment.center,
                ),

                // Slide 2: Letters for Every Moment
                _buildSlide(
                  slideIndex: 1,
                  imagePath: AppAssets.onboarding2,
                  title: 'Letters for\nEvery Moment',
                  subtitle:
                      'Share love, thoughts,\nmemories, apologies and\neverything in between.',
                  screenHeight: screenHeight,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                  titleHeight: 1.25,
                  imageAlignment: Alignment.center,
                ),

                // Slide 3: Private & Secure
                _buildSlide(
                  slideIndex: 2,
                  imagePath: AppAssets.onboarding3,
                  title: 'Private & Secure',
                  subtitle:
                      'Your letters are end-to-end\nprivate, only between you\nand your loved one.',
                  screenHeight: screenHeight,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                  imageAlignment: Alignment.center,
                ),
              ],
            ),
          ),

          // Bottom Controls: 3-Dot Indicator & Pill Button
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 3-dot indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    final isActive = index == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive
                            ? primaryBurgundy
                            : const Color(0xFFDAC7C1),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),

                // Burgundy Pill Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _onNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBurgundy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: Text(
                      _currentIndex == 2 ? 'Get Started' : 'Next',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Slide item with continuous, synced wavy clipper & matching flow line
  Widget _buildSlide({
    required int slideIndex,
    required String imagePath,
    required String title,
    required String subtitle,
    required double screenHeight,
    required Color titleColor,
    required Color subtitleColor,
    double? titleHeight,
    Alignment imageAlignment = Alignment.center,
  }) {
    final topHeight = screenHeight * 0.52;

    return Column(
      children: [
        SizedBox(
          height: topHeight,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Clipped illustration matching the continuous wave
              ClipPath(
                clipper: _ContinuousWaveClipper(slideIndex: slideIndex),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  alignment: imageAlignment,
                ),
              ),

              // Synced flow line design along the wave edge
              CustomPaint(
                painter: _ContinuousFlowLinePainter(
                  slideIndex: slideIndex,
                  lineColor: const Color(0x387B1E34),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.playfairDisplay(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: titleColor,
            height: titleHeight,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              height: 1.45,
              color: subtitleColor,
            ),
          ),
        ),
        const Spacer(),
      ],
    );
  }
}

/// A continuous harmonic wave function across all slides.
/// Slide 0 connects to Slide 1 at (width, Y1) -> (0, Y1) with identical derivative,
/// and Slide 1 connects to Slide 2 at (width, Y2) -> (0, Y2) with identical derivative.
abstract final class _WaveMath {
  static double calculateY(double globalX, double width, double height) {
    final baseY = height - 24.0;
    // Harmonic combination of two waves to create a natural, organic flow line
    final wave1 =
        12.0 * math.sin((2 * math.pi * globalX) / (width * 1.5) + 0.3);
    final wave2 =
        6.0 * math.cos((2 * math.pi * globalX) / (width * 0.75) + 1.2);
    return baseY + wave1 + wave2;
  }
}

/// Continuous wave clipper that ensures Slide N ends at the exact height & slope where Slide N+1 begins
class _ContinuousWaveClipper extends CustomClipper<Path> {
  const _ContinuousWaveClipper({required this.slideIndex});

  final int slideIndex;

  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, 0);
    path.lineTo(size.width, 0);

    final startGlobalX = slideIndex * size.width;

    // Connect from top-right down to the wave at local X = size.width
    final exitY = _WaveMath.calculateY(
      startGlobalX + size.width,
      size.width,
      size.height,
    );
    path.lineTo(size.width, exitY);

    // Sample the continuous wave backwards from size.width down to 0
    const sampleSteps = 36;
    for (int i = sampleSteps; i >= 0; i--) {
      final localX = (i / sampleSteps) * size.width;
      final globalX = startGlobalX + localX;
      final y = _WaveMath.calculateY(globalX, size.width, size.height);
      path.lineTo(localX, y);
    }

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _ContinuousWaveClipper oldClipper) =>
      oldClipper.slideIndex != slideIndex;
}

/// Paints the continuous, synchronized flow line accent directly along the wave edge
class _ContinuousFlowLinePainter extends CustomPainter {
  const _ContinuousFlowLinePainter({
    required this.slideIndex,
    required this.lineColor,
  });

  final int slideIndex;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final startGlobalX = slideIndex * size.width;
    final path = Path();

    final startY = _WaveMath.calculateY(startGlobalX, size.width, size.height);
    path.moveTo(0, startY);

    const sampleSteps = 36;
    for (int i = 1; i <= sampleSteps; i++) {
      final localX = (i / sampleSteps) * size.width;
      final globalX = startGlobalX + localX;
      final y = _WaveMath.calculateY(globalX, size.width, size.height);
      path.lineTo(localX, y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ContinuousFlowLinePainter oldDelegate) =>
      oldDelegate.slideIndex != slideIndex ||
      oldDelegate.lineColor != lineColor;
}
