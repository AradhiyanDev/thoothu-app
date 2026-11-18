import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';

class LetterSentDialog extends StatelessWidget {
  const LetterSentDialog({
    super.key,
    this.recipientName = 'Kaviya',
    this.letterId,
  });

  final String recipientName;
  final String? letterId;

  static Future<void> show(
    BuildContext context, {
    String recipientName = 'Kaviya',
    String? letterId,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          LetterSentDialog(recipientName: recipientName, letterId: letterId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.parchment,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Floating Envelope with Radiant Accents matching UX design
            Container(
              height: 160,
              width: 160,
              alignment: Alignment.center,
              child: Image.asset(
                AppAssets.letterSent,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 100,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.mark_email_read_rounded,
                    color: AppColors.burgundy,
                    size: 48,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Letter Sent! ❤️',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.burgundy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your letter has been delivered to $recipientName.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            // Primary action: View Letter
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (letterId != null) {
                    context.push(AppRoutes.letter(letterId!));
                  } else {
                    context.go(AppRoutes.inbox);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.burgundy,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'View Letter',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Secondary action: Write Another
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Write Another',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
