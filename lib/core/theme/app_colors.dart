import 'package:flutter/material.dart';

abstract final class AppColors {
  // Primary brand wine / burgundy (matches buttons, active states in UX)
  static const burgundy = Color(0xFF7B1E34);
  static const deepBurgundy = Color(0xFF5E1624);
  static const rose = Color(0xFF7B1E34);
  static const deepRose = Color(0xFF5E1624);

  // Romantic accent pinks & reds
  static const softRose = Color(0xFFD65C7A);
  static const heartRed = Color(0xFFC73652);
  static const blush = Color(0xFFF7ECED);
  static const petal = Color(0xFFE8C5CD);

  // Parchment paper & surfaces (vintage warm tones from UX)
  static const parchment = Color(0xFFF7EFE6);
  static const cream = Color(0xFFF7EFE6);
  static const ivory = Color(0xFFFFFDF9);
  static const white = Color(0xFFFFFFFF);

  // Inks & borders
  static const ink = Color(0xFF332024);
  static const muted = Color(0xFF7D6E70);
  static const border = Color(0xFFEDE4DC);
  static const gold = Color(0xFFC4984F);

  // Status
  static const success = Color(0xFF548664);
  static const error = Color(0xFFBA4545);
  static const shadow = Color(0x145A2530);

  // Gradients
  static const parchmentGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFAF6F0), Color(0xFFF3ECE2)],
  );

  static const roseGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFBF4F5), Color(0xFFFAF6F0)],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9E2C44), Color(0xFF7A2032)],
  );

  static const burgundyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8C293E), Color(0xFF6B1729)],
  );
}
