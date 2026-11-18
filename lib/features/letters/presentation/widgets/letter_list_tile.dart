import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/widgets/envelope.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_status_chip.dart';

enum LetterTileAction { archive, restore, delete }

class LetterListTile extends StatelessWidget {
  const LetterListTile({
    super.key,
    required this.letter,
    required this.currentUserId,
    required this.onTap,
    this.isSent = false,
    this.isDraft = false,
    this.onArchive,
    this.onRestore,
    this.onDelete,
  });

  final Letter letter;
  final String currentUserId;
  final VoidCallback onTap;
  final bool isSent;
  final bool isDraft;
  final VoidCallback? onArchive;
  final VoidCallback? onRestore;
  final VoidCallback? onDelete;

  bool get _hasMenu =>
      onArchive != null || onRestore != null || onDelete != null;

  @override
  Widget build(BuildContext context) {
    final isReceived = !isSent && !isDraft;
    final unread = isReceived && letter.isUnread;
    final person = isSent || isDraft ? letter.recipient : letter.sender;
    final editedAt = letter.updatedAt ?? letter.createdAt;

    return Material(
      color: unread ? AppColors.white : AppColors.white.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: unread ? AppColors.petal : AppColors.border,
            ),
            boxShadow: unread
                ? const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isReceived)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: EnvelopeThumbnail(isUnread: unread, size: 48),
                )
              else
                AppAvatar(
                  imageUrl: person?.avatarUrl,
                  initials: person?.initials ?? '?',
                  size: 46,
                ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            person?.displayName ?? 'Unknown',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.deepRose,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormatter.relative(
                            isDraft ? editedAt : letter.createdAt,
                          ),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                        if (_hasMenu) ...[
                          const SizedBox(width: 2),
                          _TileMenu(
                            isArchived: letter.isArchived,
                            onArchive: onArchive,
                            onRestore: onRestore,
                            onDelete: onDelete,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      letter.title.trim().isEmpty
                          ? 'Untitled draft'
                          : letter.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    if (isDraft && letter.content.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        letter.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (letter.isReply && !isDraft)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.reply_rounded,
                                size: 13,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Reply',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        LetterStatusChip(
                          letter: letter,
                          isReceived: isReceived,
                          isDraft: isDraft,
                        ),
                        if (letter.attachments.isNotEmpty) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_outlined,
                                size: 13,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${letter.attachments.length}',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileMenu extends StatelessWidget {
  const _TileMenu({
    required this.isArchived,
    this.onArchive,
    this.onRestore,
    this.onDelete,
  });

  final bool isArchived;
  final VoidCallback? onArchive;
  final VoidCallback? onRestore;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<LetterTileAction>(
      padding: EdgeInsets.zero,
      iconSize: 18,
      icon: const Icon(Icons.more_vert_rounded, color: AppColors.muted),
      onSelected: (action) {
        switch (action) {
          case LetterTileAction.archive:
            onArchive?.call();
          case LetterTileAction.restore:
            onRestore?.call();
          case LetterTileAction.delete:
            onDelete?.call();
        }
      },
      itemBuilder: (context) => [
        if (!isArchived && onArchive != null)
          const PopupMenuItem(
            value: LetterTileAction.archive,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.archive_outlined, size: 20),
              title: Text('Archive'),
            ),
          ),
        if (isArchived && onRestore != null)
          const PopupMenuItem(
            value: LetterTileAction.restore,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.unarchive_outlined, size: 20),
              title: Text('Restore'),
            ),
          ),
        if (onDelete != null)
          const PopupMenuItem(
            value: LetterTileAction.delete,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.error,
              ),
              title: Text(
                'Delete draft',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ),
      ],
    );
  }
}
