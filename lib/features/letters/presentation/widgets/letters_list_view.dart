import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_empty_state.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/letters_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_list_tile.dart';

class LettersListView extends StatelessWidget {
  const LettersListView({
    super.key,
    required this.state,
    required this.currentUserId,
    required this.isSent,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
    required this.onWrite,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final LettersListState state;
  final String currentUserId;
  final bool isSent;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<Letter> onOpen;
  final VoidCallback onWrite;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (state.isInitialLoading) {
      return const _LettersSkeleton();
    }

    if (state.hasError) {
      return AppErrorView(
        title: isSent
            ? 'Your sent letters are hiding'
            : 'Your letters are hiding',
        message: state.errorMessage ?? 'Please try again in a moment.',
        onRetry: onRefresh,
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 100),
          children: [
            AppEmptyState(
              icon: isSent
                  ? Icons.outbox_outlined
                  : Icons.mark_email_unread_outlined,
              title: emptyTitle,
              message: emptyMessage,
              actionLabel: 'Write a letter',
              onAction: onWrite,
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
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
          itemCount: state.items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == state.items.length) {
              return _ListFooter(
                isLoading: state.isLoadingMore,
                hasMore: state.hasMore,
              );
            }
            final letter = state.items[index];
            return LetterListTile(
              letter: letter,
              currentUserId: currentUserId,
              isSent: isSent,
              onTap: () => onOpen(letter),
            );
          },
        ),
      ),
    );
  }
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
      itemBuilder: (_, _) => const AppShimmerBox(height: 92, radius: 20),
    );
  }
}

/// Shared page scaffold for the inbox and sent tabs.
class LettersTabScaffold extends StatelessWidget {
  const LettersTabScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.state,
    required this.currentUserId,
    required this.isSent,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
    required this.onWrite,
    required this.onClearError,
    required this.emptyTitle,
    required this.emptyMessage,
    this.errorMessage,
  });

  final String title;
  final String subtitle;
  final LettersListState state;
  final String currentUserId;
  final bool isSent;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<Letter> onOpen;
  final VoidCallback onWrite;
  final VoidCallback onClearError;
  final String emptyTitle;
  final String emptyMessage;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(title),
            const SizedBox(height: 2),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        toolbarHeight: 72,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onWrite,
        icon: const Icon(Icons.edit_outlined, size: 19),
        label: const Text('Write'),
      ),
      body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          onNotification: (_) => false,
          child: LettersListView(
            state: state,
            currentUserId: currentUserId,
            isSent: isSent,
            onRefresh: onRefresh,
            onLoadMore: onLoadMore,
            onOpen: onOpen,
            onWrite: onWrite,
            emptyTitle: emptyTitle,
            emptyMessage: emptyMessage,
          ),
        ),
      ),
    );
  }
}
