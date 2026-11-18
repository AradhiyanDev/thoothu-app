import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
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
import 'package:thoothu/features/letters/presentation/widgets/envelope.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_attachments_view.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_status_chip.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_timeline.dart';

/// Reading experience for a received letter.
///
/// Loading the screen never marks the letter as read. The receipt is only
/// recorded after the envelope-opening gesture completes, which is why the
/// list, notification preview and this page can all show "Unread" safely.
class LetterReadingScreen extends StatelessWidget {
  const LetterReadingScreen({super.key, required this.letterId});

  final String letterId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LetterDetailCubit>(),
      child: _LetterReadingView(letterId: letterId),
    );
  }
}

class _LetterReadingView extends StatefulWidget {
  const _LetterReadingView({required this.letterId});

  final String letterId;

  @override
  State<_LetterReadingView> createState() => _LetterReadingViewState();
}

class _LetterReadingViewState extends State<_LetterReadingView> {
  bool _envelopeRevealed = false;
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

  void _revealLetter() {
    setState(() => _envelopeRevealed = true);
    // Fire and forget: the words are already on screen, and a failed receipt
    // can be retried through the banner without blocking reading.
    context.read<LetterDetailCubit>().openLetter();
  }

  Future<void> _retryReceipt() async {
    final opened = await context.read<LetterDetailCubit>().openLetter();
    if (!mounted) return;
    if (opened) {
      context.showSuccessSnack('They will know you have read this.');
    } else {
      context.showErrorSnack(
        'The read receipt could not be sent. Please try again.',
      );
    }
  }

  Future<void> _toggleArchive(Letter letter) async {
    final cubit = context.read<LetterDetailCubit>();
    final archiving = !letter.isArchived;
    final success = await cubit.archive(archived: archiving);
    if (!mounted) return;
    if (!success) {
      context.showErrorSnack('This letter could not be archived.');
      return;
    }
    if (archiving) {
      context.showInfoSnack('Letter tucked into your archive.');
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } else {
      context.showInfoSnack('Letter restored to your inbox.');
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
            body: Center(child: AppLoader(label: 'Unfolding your letter…')),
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

        final userId = state.currentUserId ?? '';
        final isRecipient = letter.isRecipient(userId);
        final showEnvelope =
            isRecipient && state.wasUnread && !_envelopeRevealed;

        if (showEnvelope) {
          return Scaffold(
            body: Stack(
              children: [
                EnvelopeOpeningView(
                  senderName: letter.sender?.displayName ?? 'Someone special',
                  onOpened: _revealLetter,
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _RoundBackButton(
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.go(AppRoutes.lettersTab('received'));
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.parchment,
          appBar: AppBar(
            title: const Text(
              'A letter for you',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            actions: [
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
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                children: [
                  _SenderHeader(letter: letter),
                  const SizedBox(height: 16),
                  if (letter.isRecipient(userId) && !letter.isRead) ...[
                    _ReceiptBanner(onRetry: _retryReceipt),
                    const SizedBox(height: 12),
                  ],
                  _ReadingBody(letter: letter),
                  if (!isRecipient) ...[
                    const SizedBox(height: 20),
                    _SentJourneyCard(letter: letter),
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

class _RoundBackButton extends StatelessWidget {
  const _RoundBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
      ),
    );
  }
}

class _SenderHeader extends StatelessWidget {
  const _SenderHeader({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final sender = letter.sender;
    final name = sender?.displayName ?? 'Someone special';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppAvatar(
          imageUrl: sender?.avatarUrl,
          initials: sender?.initials ?? '?',
          size: 46,
          showBorder: true,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'From $name',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormatter.letterDate(letter.sentAt ?? letter.createdAt),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        LetterStatusChip(letter: letter, isReceived: true),
      ],
    );
  }
}

class _ReadingBody extends StatelessWidget {
  const _ReadingBody({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final theme = LetterThemes.byId(letter.themeId);
    final currentUserId = context.read<SessionCubit>().state.user?.id ?? '';
    final isRecipient = letter.isRecipient(currentUserId);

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
        const SizedBox(height: 18),
        Row(
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: AppColors.muted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Private between you and ${letter.sender?.displayName ?? 'your partner'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
            ),
            if (isRecipient)
              TextButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.reply(letter.id), extra: letter),
                icon: const Icon(Icons.reply_rounded, size: 17),
                label: const Text('Reply'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.burgundy,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReceiptBanner extends StatelessWidget {
  const _ReceiptBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18, color: AppColors.rose),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your read receipt is still waiting to be sent.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: AppColors.muted,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _SentJourneyCard extends StatelessWidget {
  const _SentJourneyCard({required this.letter});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.route_outlined,
                size: 17,
                color: AppColors.burgundy,
              ),
              const SizedBox(width: 8),
              Text(
                'Its journey',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LetterTimeline(letter: letter),
        ],
      ),
    );
  }
}
