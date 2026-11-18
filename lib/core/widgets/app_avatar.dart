import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.imageUrl,
    required this.initials,
    this.size = 48,
    this.backgroundColor = AppColors.blush,
    this.foregroundColor = AppColors.deepRose,
    this.showBorder = false,
  });

  final String? imageUrl;
  final String initials;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Text(
        initials,
        style: TextStyle(
          color: foregroundColor,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );

    final avatar = imageUrl == null || imageUrl!.isEmpty
        ? fallback
        : ClipOval(
            child: CachedNetworkImage(
              imageUrl: imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (context, url) => fallback,
              errorWidget: (context, url, error) => fallback,
            ),
          );

    if (!showBorder) return avatar;

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: avatar,
    );
  }
}

class AppAvatarStack extends StatelessWidget {
  const AppAvatarStack({
    super.key,
    required this.avatars,
    this.overlap = 14,
    this.size = 32,
  });

  final List<AppAvatar> avatars;
  final double overlap;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (avatars.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: size,
      width: size + (avatars.length - 1) * (size - overlap),
      child: Stack(
        children: [
          for (var i = 0; i < avatars.length; i++)
            Positioned(
              left: i * (size - overlap),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: AppColors.white, width: 2),
                  ),
                ),
                child: avatars[i],
              ),
            ),
        ],
      ),
    );
  }
}
