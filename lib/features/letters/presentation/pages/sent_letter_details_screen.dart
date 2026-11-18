import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/letter_detail_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_attachments_view.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_status_chip.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_timeline.dart';

/// Sender-facing view of a letter and its delivery journey.
///
/// The timeline is the source of truth here: Sent, Delivered and Opened/Read
/// show their timestamps, and delivery that has not been confirmed stays in a
/// gentle pending state instead of being presented as complete.
class SentLetterDetailsScreen extends StatelessWidget {
  const SentLetterDetailsScreen({super.key, required this.letterId});

  final String letterId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LetterDetailCubit>(),
      child: _SentLetterDetailsView(letterId: letterId),
    );
  }
}

class _SentLetterDetailsView extends StatefulWidget {
  const _SentLetterDetailsView({required this.letterId});

  final String letterId;

  @override
  State<_SentLetterDetailsView> createState() => _SentLetterDetailsViewState();
}

class _SentLetterDetailsViewState extends State<_SentLetterDetailsView> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<SessionCubit>().state.user?.id ?? '';
    await context.read<LetterDetailCubit>().load(widget.letterId, userId);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleArchive(Letter letter) async {
    final archiving = !letter.isArchived;
    final success = await context.read<LetterDetailCubit>().archive(
      archived: archiving,
    );
    if (!mounted) return;
    if (!success) {
      context.showErrorSnack('This letter could not be archived.');
      return;
    }
    if (archiving) {
      context.showInfoSnack('Letter moved to your archive.');
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } else {
      context.showInfoSnack('Letter restored to Sent.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LetterDetailCubit, LetterDetailState>(
      listenWhen: (previous, current) =>
          current.errorMessage != null &&
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        context.showErrorSnack(state.errorMessage!);
      },
      builder: (context, state) {
        final letter = state.letter;

        if ((_loading || state.isLoading) && letter == null) {
          return const Scaffold(
            backgroundColor: AppColors.parchment,
            body: Center(child: AppLoader(label: 'Following your letter…')),
          );
        }

        if (state.hasError && letter == null) {
          return Scaffold(
            backgroundColor: AppColors.parchment,
            appBar: AppBar(),
            body: Center(
              child: AppErrorView(
                title: 'This letter is out of reach',
                message:
                    state.errorMessage ??
                    'It may have been removed, or you may not have access.',
                onRetry: _load,
              ),
            ),
          );
        }

        if (letter == null) {
          return const Scaffold(
            backgroundColor: AppColors.parchment,
            body: Center(
              child: AppErrorView(
                title: 'Letter not found',
                message: 'This letter may no longer exist.',
              ),
            ),
          );
        }

        final currentUserId = state.currentUserId ?? '';
        final isSender = letter.isSender(currentUserId);

        return Scaffold(
          backgroundColor: AppColors.parchment,
          appBar: AppBar(
            title: const Text(
              'Its journey',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh journey',
                onPressed: () => context.read<LetterDetailCubit>().refresh(),
                icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
              ),
              IconButton(
                tooltip: letter.isArchived
                    ? 'Restore letter'
                    : 'Archive letter',
                onPressed: () => _toggleArchive(letter),
                icon: Icon(
                  letter.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () => context.read<LetterDetailCubit>().refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                children: [
                  _RecipientHeader(letter: letter),
                  const SizedBox(height: 16),
                  _JourneyCard(letter: letter),
                  const SizedBox(height: 16),
                  _DeliveredNotice(letter: letter),
                  if (letter.deliveredAt == null) const SizedBox(height: 14),
                  _SentLetterBody(letter: letter),
                  if (!isSender) ...[
                    const SizedBox(height: 18),
                    Text(
                      'This is the recipient view.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecipientHeader extends StatelessWidget {
  const _RecipientHeader({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final recipient = letter.recipient;
    return Row(
      children: [
        AppAvatar(
          imageUrl: recipient?.avatarUrl,
          initials: recipient?.initials ?? '?',
          size: 46,
          showBorder: true,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To ${recipient?.displayName ?? 'your love'}',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'Sent ${DateFormatter.letterDate(letter.sentAt ?? letter.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        LetterStatusChip(letter: letter, isReceived: false),
      ],
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.white, Color(0xFFFFFAF7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.route_outlined,
                size: 18,
                color: AppColors.burgundy,
              ),
              const SizedBox(width: 8),
              Text(
                'Every step of the way',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LetterTimeline(letter: letter),
        ],
      ),
    );
  }
}

class _DeliveredNotice extends StatelessWidget {
  const _DeliveredNotice({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    if (letter.deliveredAt == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.rose,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Delivery is still being confirmed. This can take a moment.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (letter.readAt != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF5EF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD5E6D8)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.favorite_rounded,
              size: 16,
              color: AppColors.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'They read your words ${DateFormatter.relative(letter.readAt!)}.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _SentLetterBody extends StatelessWidget {
  const _SentLetterBody({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final theme = LetterThemes.byId(letter.themeId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LetterPaper(
          title: letter.title,
          content: letter.content,
          theme: theme,
          senderName: letter.sender?.displayName,
          recipientName: letter.recipient?.displayName,
          date: letter.sentAt ?? letter.createdAt,
        ),
        if (letter.attachments.isNotEmpty)
          LetterAttachmentsView(attachments: letter.attachments),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: AppColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              'Only the two of you can read this letter',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
