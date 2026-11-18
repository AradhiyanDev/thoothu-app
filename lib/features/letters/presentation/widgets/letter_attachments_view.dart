import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

class LetterAttachmentsView extends StatelessWidget {
  const LetterAttachmentsView({
    super.key,
    required this.attachments,
    this.onRemove,
  });

  final List<LetterAttachment> attachments;
  final ValueChanged<LetterAttachment>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 15,
              color: AppColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              attachments.length == 1
                  ? '1 keepsake'
                  : '${attachments.length} keepsakes',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: attachments.length == 1 ? 1 : 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: attachments.length == 1 ? 1.5 : 1,
          ),
          itemCount: attachments.length,
          itemBuilder: (context, index) {
            final attachment = attachments[index];
            return _AttachmentTile(
              attachment: attachment,
              onRemove: onRemove == null ? null : () => onRemove!(attachment),
              onTap: attachment.url == null
                  ? null
                  : () => _openViewer(context, attachment),
            );
          },
        ),
      ],
    );
  }

  void _openViewer(BuildContext context, LetterAttachment attachment) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              maxScale: 4,
              child: CachedNetworkImage(
                imageUrl: attachment.url!,
                fit: BoxFit.contain,
                errorWidget: (context, url, error) => const _AttachmentError(),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.onTap,
    this.onRemove,
  });

  final LetterAttachment attachment;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (attachment.url == null)
              const _AttachmentError()
            else
              CachedNetworkImage(
                imageUrl: attachment.url!,
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.rose,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => const _AttachmentError(),
              ),
            if (onRemove != null)
              Positioned(
                top: 5,
                right: 5,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: Colors.white,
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

class _AttachmentError extends StatelessWidget {
  const _AttachmentError();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.blush,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: AppColors.muted, size: 22),
          SizedBox(height: 4),
          Text(
            'Preview unavailable',
            style: TextStyle(fontSize: 10, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
