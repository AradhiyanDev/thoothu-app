import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_empty_state.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/letter_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_list_tile.dart';

class LetterListView extends StatelessWidget {
  const LetterListView({
    super.key,
    required this.state,
    required this.currentUserId,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
    required this.onWrite,
    required this.emptyTitle,
    required this.emptyMessage,
    this.onArchive,
    this.onRestore,
    this.onDelete,
    this.onClearSearch,
    this.bottomPadding = 110,
  });

  final LetterListState state;
  final String currentUserId;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<Letter> onOpen;
  final VoidCallback onWrite;
  final String emptyTitle;
  final String emptyMessage;
  final ValueChanged<Letter>? onArchive;
  final ValueChanged<Letter>? onRestore;
  final ValueChanged<Letter>? onDelete;
  final VoidCallback? onClearSearch;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    if (state.isInitialLoading) {
      return const _LettersSkeleton();
    }

    if (state.hasError) {
      return AppErrorView(
        title: 'Your letters are hiding',
        message: state.errorMessage ?? 'Please try again in a moment.',
        onRetry: onRefresh,
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 40, 20, bottomPadding),
          children: [
            AppEmptyState(
              icon: _emptyIcon(state.mode),
              title: emptyTitle,
              message: emptyMessage,
              actionLabel: state.mode == LetterListMode.archived
                  ? null
                  : 'Write a letter',
              onAction: state.mode == LetterListMode.archived ? null : onWrite,
            ),
          ],
        ),
      );
    }

    final items = state.visibleItems;
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 40, 20, bottomPadding),
          children: [
            AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No letters match “${state.query.trim()}”',
              message: 'Try a different name or a few words from the letter.',
              actionLabel: 'Clear search',
              onAction: onClearSearch,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.pixels >=
              notification.metrics.maxScrollExtent - 240) {
            onLoadMore();
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
          itemCount: items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == items.length) {
              return _ListFooter(
                isLoading: state.isLoadingMore,
                hasMore: state.hasMore,
              );
            }
            final letter = items[index];
            final isDraft = state.mode == LetterListMode.drafts;
            final isSent = isDraft || letter.senderId == currentUserId;
            return LetterListTile(
              letter: letter,
              currentUserId: currentUserId,
              isSent: isSent,
              isDraft: isDraft,
              onTap: () => onOpen(letter),
              onArchive: state.mode == LetterListMode.archived || isDraft
                  ? null
                  : onArchive == null
                  ? null
                  : () => onArchive!(letter),
              onRestore: state.mode == LetterListMode.archived
                  ? () => onRestore?.call(letter)
                  : null,
              onDelete: isDraft ? () => onDelete?.call(letter) : null,
            );
          },
        ),
      ),
    );
  }

  IconData _emptyIcon(LetterListMode mode) => switch (mode) {
    LetterListMode.received => Icons.mark_email_unread_outlined,
    LetterListMode.sent => Icons.outbox_outlined,
    LetterListMode.drafts => Icons.edit_note_rounded,
    LetterListMode.archived => Icons.inventory_2_outlined,
  };
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.isLoading, required this.hasMore});

  final bool isLoading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: AppLoader(size: 18),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Column(
          children: [
            const Icon(Icons.favorite, size: 14, color: AppColors.petal),
            const SizedBox(height: 6),
            Text(
              'You have reached the beginning.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }
    return const SizedBox(height: 20);
  }
}

class _LettersSkeleton extends StatelessWidget {
  const _LettersSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const AppShimmerBox(height: 100, radius: 20),
    );
  }
}
