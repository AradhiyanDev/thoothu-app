import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/letter_themes.dart';

class LetterPaper extends StatelessWidget {
  const LetterPaper({
    super.key,
    required this.title,
    required this.content,
    required this.theme,
    this.senderName,
    this.recipientName,
    this.date,
    this.compact = false,
    this.padding,
    this.showHeader = true,
  });

  final String title;
  final String content;
  final LetterThemeOption theme;
  final String? senderName;
  final String? recipientName;
  final DateTime? date;
  final bool compact;
  final EdgeInsets? padding;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final contentPadding =
        padding ??
        EdgeInsets.symmetric(
          horizontal: compact ? 20 : 26,
          vertical: compact ? 22 : 30,
        );

    return Container(
      decoration: BoxDecoration(
        gradient: theme.previewGradient,
        borderRadius: BorderRadius.circular(compact ? 18 : 24),
        border: Border.all(
          color: theme.borderColor ?? theme.accentColor.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.textColor.withValues(alpha: 0.09),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: CustomPaint(
        painter: theme.isLined
            ? _RuledPaperPainter(
                color: theme.accentColor.withValues(alpha: 0.14),
              )
            : null,
        child: Padding(
          padding: contentPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showHeader) ...[
                Row(
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      size: 11,
                      color: theme.accentColor.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: theme.accentColor.withValues(alpha: 0.28),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.favorite_rounded,
                      size: 11,
                      color: theme.accentColor.withValues(alpha: 0.8),
                    ),
                  ],
                ),
                if (senderName != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    senderName!,
                    style: theme.bodyStyle.copyWith(
                      fontSize: compact ? 13 : 14,
                      color: theme.accentColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
                if (recipientName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'To $recipientName',
                    style: theme.bodyStyle.copyWith(
                      fontSize: compact ? 12 : 13,
                      color: theme.accentColor.withValues(alpha: 0.8),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                SizedBox(height: compact ? 10 : 16),
                Text(
                  title,
                  style: theme.titleStyle.copyWith(fontSize: compact ? 19 : 23),
                ),
                SizedBox(height: compact ? 12 : 18),
              ],
              Text(
                content,
                style: theme.bodyStyle.copyWith(fontSize: compact ? 14 : 16),
              ),
              SizedBox(height: compact ? 14 : 24),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: theme.accentColor.withValues(alpha: 0.22),
                    ),
                  ),
                ],
              ),
              if (date != null) ...[
                const SizedBox(height: 10),
                Text(
                  _formatDate(date!),
                  style: theme.bodyStyle.copyWith(
                    fontSize: compact ? 10 : 11,
                    color: theme.accentColor.withValues(alpha: 0.85),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime value) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final local = value.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}

class _RuledPaperPainter extends CustomPainter {
  _RuledPaperPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.8;
    const spacing = 28.0;
    var y = 96.0;
    while (y < size.height) {
      canvas.drawLine(Offset(20, y), Offset(size.width - 20, y), paint);
      y += spacing;
    }
  }

  @override
  bool shouldRepaint(covariant _RuledPaperPainter oldDelegate) =>
      oldDelegate.color != color;
}
