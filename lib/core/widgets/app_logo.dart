import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 80, this.showGlow = false});

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: showGlow
          ? BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.burgundy.withValues(alpha: 0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            )
          : null,
      child: Image.asset(
        AppAssets.appLogo,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Container(
          decoration: const BoxDecoration(
            color: AppColors.burgundy,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.mail_outline_rounded,
            color: AppColors.white,
            size: size * 0.45,
          ),
        ),
      ),
    );
  }
}

class AppWordmark extends StatelessWidget {
  const AppWordmark({
    super.key,
    this.alignment = CrossAxisAlignment.center,
    this.compact = false,
    this.showTagline = true,
  });

  final CrossAxisAlignment alignment;
  final bool compact;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'THOODHU',
          textAlign: TextAlign.center,
          style: GoogleFonts.playfairDisplay(
            color: AppColors.burgundy,
            fontWeight: FontWeight.w700,
            letterSpacing: compact ? 2.0 : 3.5,
            fontSize: compact ? 20 : 28,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'தூது',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.burgundy,
            fontWeight: FontWeight.w600,
            fontSize: 22,
            letterSpacing: 1.5,
          ),
        ),
        if (showTagline && !compact) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'A private space for letters, love and memories.',
              textAlign: TextAlign.center,
              style: GoogleFonts.playfairDisplay(
                color: AppColors.muted,
                fontStyle: FontStyle.italic,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
