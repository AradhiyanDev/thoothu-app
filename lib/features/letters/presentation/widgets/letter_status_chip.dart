import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

/// Compact status label used in lists and on the home activity card.
///
/// Recipients only ever see Unread/Read. Senders see the delivery lifecycle.
class LetterStatusChip extends StatelessWidget {
  const LetterStatusChip({
    super.key,
    required this.letter,
    required this.isReceived,
    this.isDraft = false,
  });

  final Letter letter;
  final bool isReceived;
  final bool isDraft;

  @override
  Widget build(BuildContext context) {
    final spec = _resolve();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: spec.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: spec.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(spec.icon, size: 11, color: spec.foreground),
          const SizedBox(width: 4),
          Text(
            spec.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: spec.foreground,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  _ChipSpec _resolve() {
    if (isDraft || letter.status == LetterStatus.draft) {
      return const _ChipSpec(
        label: 'Draft',
        icon: Icons.edit_note_rounded,
        foreground: AppColors.muted,
        background: Color(0xFFF4F0EC),
        border: AppColors.border,
      );
    }

    if (isReceived) {
      if (!letter.isRead) {
        return const _ChipSpec(
          label: 'Unread',
          icon: Icons.mark_email_unread_outlined,
          foreground: AppColors.deepRose,
          background: AppColors.blush,
          border: AppColors.petal,
        );
      }
      return const _ChipSpec(
        label: 'Read',
        icon: Icons.mark_email_read_outlined,
        foreground: AppColors.success,
        background: Color(0xFFEEF5EF),
        border: Color(0xFFD5E6D8),
      );
    }

    return switch (letter.status) {
      LetterStatus.read => const _ChipSpec(
        label: 'Read',
        icon: Icons.favorite_rounded,
        foreground: AppColors.success,
        background: Color(0xFFEEF5EF),
        border: Color(0xFFD5E6D8),
      ),
      LetterStatus.opened => const _ChipSpec(
        label: 'Opened',
        icon: Icons.drafts_outlined,
        foreground: AppColors.deepRose,
        background: AppColors.blush,
        border: AppColors.petal,
      ),
      LetterStatus.delivered => _ChipSpec(
        label: letter.deliveredAt == null ? 'Sending…' : 'Delivered',
        icon: letter.deliveredAt == null
            ? Icons.schedule_rounded
            : Icons.mark_email_read_outlined,
        foreground: letter.deliveredAt == null
            ? AppColors.muted
            : AppColors.deepRose,
        background: letter.deliveredAt == null
            ? const Color(0xFFF4F0EC)
            : AppColors.blush,
        border: letter.deliveredAt == null ? AppColors.border : AppColors.petal,
      ),
      LetterStatus.sent => const _ChipSpec(
        label: 'Sent',
        icon: Icons.send_rounded,
        foreground: AppColors.muted,
        background: Color(0xFFF4F0EC),
        border: AppColors.border,
      ),
      LetterStatus.draft => const _ChipSpec(
        label: 'Draft',
        icon: Icons.edit_note_rounded,
        foreground: AppColors.muted,
        background: Color(0xFFF4F0EC),
        border: AppColors.border,
      ),
    };
  }
}

class _ChipSpec {
  const _ChipSpec({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;
}
