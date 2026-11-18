import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';

extension AppSnackBars on BuildContext {
  void showSuccessSnack(String message) =>
      _show(message, icon: Icons.check_circle_outline_rounded);

  void showErrorSnack(String message) =>
      _show(message, icon: Icons.error_outline_rounded, isError: true);

  void showInfoSnack(String message) =>
      _show(message, icon: Icons.favorite_outline_rounded);

  void _show(String message, {required IconData icon, bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isError ? const Color(0xFFFFB4B4) : AppColors.petal,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: icon == null
          ? null
          : Icon(
              icon,
              size: 30,
              color: destructive ? AppColors.error : AppColors.rose,
            ),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? AppColors.error : AppColors.rose,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
