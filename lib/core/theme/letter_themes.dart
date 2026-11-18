import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/app_theme.dart';

class LetterThemeOption extends Equatable {
  const LetterThemeOption({
    required this.id,
    required this.name,
    required this.description,
    required this.paperColor,
    required this.accentColor,
    required this.textColor,
    required this.previewGradient,
    this.isLined = false,
    this.borderColor,
  });

  final String id;
  final String name;
  final String description;
  final Color paperColor;
  final Color accentColor;
  final Color textColor;
  final LinearGradient previewGradient;
  final bool isLined;
  final Color? borderColor;

  TextStyle get titleStyle => TextStyle(
    fontFamily: AppTheme.serifFamily,
    fontFamilyFallback: AppTheme.serifFallback,
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w600,
    color: textColor,
  );

  TextStyle get bodyStyle => TextStyle(
    fontFamily: AppTheme.serifFamily,
    fontFamilyFallback: AppTheme.serifFallback,
    fontSize: 16,
    height: 1.75,
    color: textColor.withValues(alpha: 0.92),
  );

  @override
  List<Object?> get props => [id, name, paperColor, accentColor, textColor];
}

abstract final class LetterThemes {
  static const classic = LetterThemeOption(
    id: 'classic',
    name: 'Classic paper',
    description: 'Warm cream with a timeless feel',
    paperColor: Color(0xFFFFF8E7),
    accentColor: Color(0xFFB08968),
    textColor: Color(0xFF4B3A2F),
    borderColor: Color(0xFFE8D9BE),
    isLined: true,
    previewGradient: LinearGradient(
      colors: [Color(0xFFFFF8E7), Color(0xFFF7EAD1)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const romantic = LetterThemeOption(
    id: 'romantic',
    name: 'Romantic pink',
    description: 'Soft blush for heartfelt words',
    paperColor: Color(0xFFFFEBF1),
    accentColor: Color(0xFFD96C8A),
    textColor: Color(0xFF5A2A3A),
    borderColor: Color(0xFFF6CDD8),
    previewGradient: LinearGradient(
      colors: [Color(0xFFFFE8EF), Color(0xFFFFD6E2)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const vintage = LetterThemeOption(
    id: 'vintage',
    name: 'Vintage',
    description: 'Sepia tones and old-world charm',
    paperColor: Color(0xFFF3E5CB),
    accentColor: Color(0xFF9C7A4C),
    textColor: Color(0xFF4A3B2A),
    borderColor: Color(0xFFDCC9A8),
    isLined: true,
    previewGradient: LinearGradient(
      colors: [Color(0xFFF5E8CF), Color(0xFFE7D3AE)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const minimal = LetterThemeOption(
    id: 'minimal',
    name: 'Minimal white',
    description: 'Clean, quiet and modern',
    paperColor: AppColors.white,
    accentColor: Color(0xFFA8A29E),
    textColor: Color(0xFF374151),
    borderColor: Color(0xFFEDE9E6),
    previewGradient: LinearGradient(
      colors: [Color(0xFFFFFFFF), Color(0xFFF7F4F2)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const all = [classic, romantic, vintage, minimal];

  static const fallback = classic;

  static LetterThemeOption byId(String? id) {
    if (id == null) return fallback;
    return all.firstWhere((theme) => theme.id == id, orElse: () => fallback);
  }
}
