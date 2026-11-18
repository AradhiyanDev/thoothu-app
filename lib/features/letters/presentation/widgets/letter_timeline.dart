import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

class LetterTimeline extends StatelessWidget {
  const LetterTimeline({super.key, required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final steps = [
      _TimelineStep(
        title: 'Sent',
        subtitle: 'Sealed with care',
        timestamp: letter.sentAt ?? letter.createdAt,
        done: true,
        icon: Icons.send_rounded,
      ),
      _TimelineStep(
        title: 'Delivered',
        subtitle: letter.deliveredAt == null
            ? 'Waiting for delivery…'
            : 'Arrived in their inbox',
        timestamp: letter.deliveredAt,
        done: letter.deliveredAt != null,
        icon: Icons.mark_email_read_outlined,
      ),
      _TimelineStep(
        title: 'Opened',
        subtitle: letter.openedAt == null
            ? 'They have not opened it yet'
            : 'The envelope was opened',
        timestamp: letter.openedAt,
        done: letter.openedAt != null,
        icon: Icons.drafts_outlined,
      ),
      _TimelineStep(
        title: 'Read',
        subtitle: letter.readAt == null
            ? 'Reading the words comes next'
            : 'Your words have been read',
        timestamp: letter.readAt,
        done: letter.readAt != null,
        icon: Icons.favorite_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < steps.length; index++)
          _TimelineRow(step: steps[index], isLast: index == steps.length - 1),
      ],
    );
  }
}

class _TimelineStep {
  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.done,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final DateTime? timestamp;
  final bool done;
  final IconData icon;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.isLast});

  final _TimelineStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final accent = step.done ? AppColors.burgundy : AppColors.muted;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: step.done ? AppColors.blush : AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: step.done ? AppColors.rose : AppColors.border,
                      width: 1.4,
                    ),
                  ),
                  child: Icon(step.icon, size: 13, color: accent),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: step.done ? AppColors.petal : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: step.done
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: step.done
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                        ),
                      ),
                      if (step.timestamp != null)
                        Text(
                          DateFormatter.letterDate(step.timestamp!),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: step.done ? AppColors.muted : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
