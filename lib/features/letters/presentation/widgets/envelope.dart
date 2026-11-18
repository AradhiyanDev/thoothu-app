import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';

class EnvelopeThumbnail extends StatelessWidget {
  const EnvelopeThumbnail({super.key, this.isUnread = false, this.size = 52});

  final bool isUnread;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: CustomPaint(
        painter: _EnvelopeThumbnailPainter(isUnread: isUnread),
      ),
    );
  }
}

class _EnvelopeThumbnailPainter extends CustomPainter {
  _EnvelopeThumbnailPainter({required this.isUnread});

  final bool isUnread;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.height * 0.12, size.width, size.height * 0.84),
      Radius.circular(size.width * 0.12),
    );
    final fill = Paint()
      ..color = isUnread ? AppColors.white : AppColors.cream
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = isUnread ? AppColors.petal : AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(rect, fill);
    canvas.drawRRect(rect, border);

    final flap = Path()
      ..moveTo(rect.left + 1, rect.top + 1)
      ..lineTo(rect.center.dx, rect.center.dy + size.height * 0.08)
      ..lineTo(rect.right - 1, rect.top + 1);
    canvas.drawPath(
      flap,
      Paint()
        ..color = isUnread
            ? AppColors.blush
            : AppColors.border.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      flap,
      Paint()
        ..color = isUnread ? AppColors.petal : AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final center = Offset(rect.center.dx, rect.center.dy + size.height * 0.02);
    final heartSize = size.width * 0.11;
    final heart = Path()
      ..moveTo(center.dx, center.dy + heartSize * 0.75)
      ..cubicTo(
        center.dx - heartSize * 1.4,
        center.dy - heartSize * 0.2,
        center.dx - heartSize * 0.5,
        center.dy - heartSize * 1.1,
        center.dx,
        center.dy - heartSize * 0.35,
      )
      ..cubicTo(
        center.dx + heartSize * 0.5,
        center.dy - heartSize * 1.1,
        center.dx + heartSize * 1.4,
        center.dy - heartSize * 0.2,
        center.dx,
        center.dy + heartSize * 0.75,
      );
    canvas.drawPath(
      heart,
      Paint()
        ..color = isUnread
            ? AppColors.rose
            : AppColors.muted.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _EnvelopeThumbnailPainter oldDelegate) =>
      oldDelegate.isUnread != isUnread;
}

class EnvelopeOpeningView extends StatefulWidget {
  const EnvelopeOpeningView({
    super.key,
    required this.senderName,
    required this.onOpened,
  });

  final String senderName;
  final VoidCallback onOpened;

  @override
  State<EnvelopeOpeningView> createState() => _EnvelopeOpeningViewState();
}

class _EnvelopeOpeningViewState extends State<EnvelopeOpeningView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  bool _opening = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    await _controller.forward();
    if (mounted) widget.onOpened();
  }

  double _segment(double start, double end) {
    if (_controller.value <= start) return 0;
    if (_controller.value >= end) return 1;
    return Curves.easeInOut.transform(
      (_controller.value - start) / (end - start),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.roseGradient),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'A letter from',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    letterSpacing: 1.8,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.senderName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 34),
                GestureDetector(
                  onTap: _open,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      final flap = _segment(0, 0.45);
                      final letter = _segment(0.3, 0.82);
                      final fade = 1 - _segment(0.88, 1);
                      return Opacity(
                        opacity: fade.clamp(0.001, 1.0),
                        child: SizedBox(
                          width: 310,
                          height: 250,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                top: 36 - 78 * letter,
                                child: Transform.scale(
                                  scale: 1 + 0.06 * letter,
                                  child: _LetterPeek(progress: letter),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                child: _EnvelopeShell(flapProgress: flap),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 30),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _opening
                      ? Text(
                          'Opening…',
                          key: const ValueKey('opening'),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.deepRose),
                        )
                      : Column(
                          key: const ValueKey('tap'),
                          children: [
                            const Icon(
                              Icons.touch_app_outlined,
                              color: AppColors.rose,
                              size: 20,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tap the envelope to open',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.muted),
                            ),
                          ],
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

class _LetterPeek extends StatelessWidget {
  const _LetterPeek({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      height: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFEADFC6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.favorite, color: AppColors.rose, size: 16),
          const SizedBox(height: 16),
          Container(height: 1, color: const Color(0xFFE5D8BC)),
          const SizedBox(height: 14),
          Container(height: 1, color: const Color(0xFFE5D8BC)),
          const SizedBox(height: 14),
          Container(height: 1, color: const Color(0xFFE5D8BC)),
          const SizedBox(height: 14),
          Container(width: 120, height: 1, color: const Color(0xFFE5D8BC)),
        ],
      ),
    );
  }
}

class _EnvelopeShell extends StatelessWidget {
  const _EnvelopeShell({required this.flapProgress});

  final double flapProgress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 310,
      height: 200,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFBE3E9), Color(0xFFF6CDD8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.petal),
              boxShadow: [
                BoxShadow(
                  color: AppColors.rose.withValues(alpha: 0.22),
                  blurRadius: 30,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 44,
            child: Transform.rotate(
              angle: math.pi / 4,
              origin: const Offset(0, 55),
              child: Container(
                height: 1,
                color: AppColors.petal.withValues(alpha: 0.55),
              ),
            ),
          ),
          Transform(
            alignment: Alignment.topCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateX(-math.pi * 0.92 * flapProgress),
            child: ClipPath(
              clipper: _FlapClipper(),
              child: Container(
                width: 310,
                height: 122,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFF8D5DE), Color(0xFFF2BFCD)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Opacity(
              opacity: (1 - flapProgress).clamp(0.0, 1.0),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.rose,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.deepRose.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlapClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
