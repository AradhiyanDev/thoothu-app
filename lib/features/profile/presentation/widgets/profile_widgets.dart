import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';

class ProfileAvatarEditor extends StatelessWidget {
  const ProfileAvatarEditor({
    super.key,
    required this.initials,
    required this.onPick,
    this.currentAvatarUrl,
    this.selectedBytes,
    this.isLoading = false,
  });

  final String initials;
  final VoidCallback onPick;
  final String? currentAvatarUrl;
  final Uint8List? selectedBytes;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final avatar = selectedBytes != null
        ? ClipOval(
            child: Image.memory(
              selectedBytes!,
              width: 104,
              height: 104,
              fit: BoxFit.cover,
            ),
          )
        : AppAvatar(imageUrl: currentAvatarUrl, initials: initials, size: 104);

    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: avatar,
          ),
          Positioned(
            right: -2,
            bottom: 2,
            child: Material(
              color: AppColors.rose,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: isLoading ? null : onPick,
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(9),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt_outlined,
                          size: 17,
                          color: AppColors.white,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UsernameStatus extends StatelessWidget {
  const UsernameStatus({
    super.key,
    required this.isChecking,
    required this.available,
    this.message,
  });

  final bool isChecking;
  final bool? available;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (!isChecking && available == null && message == null) {
      return const SizedBox.shrink();
    }

    final color = isChecking
        ? AppColors.muted
        : available == true
        ? AppColors.success
        : available == false
        ? AppColors.error
        : AppColors.muted;
    final icon = isChecking
        ? Icons.hourglass_empty_rounded
        : available == true
        ? Icons.check_circle_outline_rounded
        : available == false
        ? Icons.cancel_outlined
        : Icons.info_outline_rounded;

    return Padding(
      padding: const EdgeInsets.only(top: 7, left: 4),
      child: Row(
        children: [
          if (isChecking)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: AppColors.muted,
              ),
            )
          else
            Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              isChecking ? 'Checking availability…' : message ?? '',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileStatCard extends StatelessWidget {
  const ProfileStatCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppColors.rose),
          const SizedBox(height: 7),
          Text(
            '$value',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
