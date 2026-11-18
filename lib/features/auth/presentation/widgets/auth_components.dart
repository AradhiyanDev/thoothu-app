import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:thoothu/core/constants/app_assets.dart';

// ─────────────────────────────────────────────
// Design System Decorative Components
// ─────────────────────────────────────────────

enum LeafPosition { topRight, bottomLeft, bottomRight }

class LeafDecoration extends StatelessWidget {
  const LeafDecoration({super.key, required this.position});
  final LeafPosition position;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(90, 90),
      painter: _LeafPainter(position: position),
    );
  }
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter({required this.position});
  final LeafPosition position;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final stemPaint = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.22)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    _drawLeaf(canvas, paint, stemPaint, size, 0);
    _drawLeaf(canvas, paint, stemPaint, size, 1);
    _drawLeaf(canvas, paint, stemPaint, size, 2);
  }

  void _drawLeaf(Canvas canvas, Paint fill, Paint stem, Size size, int index) {
    canvas.save();

    double tx, ty;
    double angle;

    switch (position) {
      case LeafPosition.topRight:
        tx = size.width;
        ty = 0;
        angle = math.pi / 4 + index * 0.35;
      case LeafPosition.bottomLeft:
        tx = 0;
        ty = size.height;
        angle = -math.pi / 4 - index * 0.35;
      case LeafPosition.bottomRight:
        tx = size.width;
        ty = size.height;
        angle = math.pi * 0.75 + index * 0.35;
    }

    canvas.translate(tx, ty);
    canvas.rotate(angle);

    final offset = index * 10.0;
    final path = Path();
    path.moveTo(0, offset);
    path.cubicTo(12, offset - 10, 22, offset - 4, 18, offset + 14);
    path.cubicTo(12, offset + 20, 0, offset + 14, 0, offset);
    canvas.drawPath(path, fill);
    canvas.drawLine(Offset(0, offset), Offset(18, offset + 14), stem);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LeafPainter old) => false;
}

/// Small heart divider used beneath titles
class AuthHeartDividerSmall extends StatelessWidget {
  const AuthHeartDividerSmall({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 1,
          color: const Color(0xFF801D36).withValues(alpha: 0.35),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(Icons.favorite, size: 12, color: Color(0xFF801D36)),
        ),
        Container(
          width: 36,
          height: 1,
          color: const Color(0xFF801D36).withValues(alpha: 0.35),
        ),
      ],
    );
  }
}

/// Full-width heart divider used inside cards
class AuthHeartDivider extends StatelessWidget {
  const AuthHeartDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: const Color(0xFFEDD5D9))),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.favorite, size: 14, color: Color(0xFF801D36)),
          ),
          Expanded(child: Container(height: 1, color: const Color(0xFFEDD5D9))),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Auth Form & Navigation Components
// ─────────────────────────────────────────────

/// Back button matching the spec (circular with border and light shadow)
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFEDD5D9), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          size: 20,
          color: Color(0xFF801D36),
        ),
      ),
    );
  }
}

/// Logo container with rounded box, image, and THOODHU / தூது wordmark
class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFFFDE7E9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF801D36).withValues(alpha: 0.15),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF801D36).withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(10),
          child: Image.asset(AppAssets.appLogo, fit: BoxFit.contain),
        ),
        const SizedBox(height: 8),
        const Text(
          'THOODHU',
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Color(0xFF801D36),
            letterSpacing: 1.8,
          ),
        ),
        const Text(
          'தூது',
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: Color(0xFF801D36),
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Form Card container (white, 16px radius, subtle shadow)
class AuthFormCard extends StatelessWidget {
  const AuthFormCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF801D36).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Input field matching design spec (12px radius, icon, states)
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscured = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onFieldSubmitted,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        color: Color(0xFF2A1216),
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          color: const Color(0xFF801D36).withValues(alpha: 0.4),
        ),
        prefixIcon: Icon(
          widget.icon,
          size: 18,
          color: const Color(0xFF801D36).withValues(alpha: 0.6),
        ),
        suffixIcon: widget.obscureText
            ? IconButton(
                onPressed: () => setState(() => _obscured = !_obscured),
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: const Color(0xFF801D36).withValues(alpha: 0.5),
                ),
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFFDF8F9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEDD5D9), width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEDD5D9), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF801D36), width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFBA4545), width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFBA4545), width: 1.6),
        ),
      ),
    );
  }
}

/// Primary button (burgundy #801D36, 10px radius)
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF801D36),
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: const Color(0xFF801D36).withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isLoading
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
                  if (icon != null) ...[
                    Icon(icon, size: 16),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
