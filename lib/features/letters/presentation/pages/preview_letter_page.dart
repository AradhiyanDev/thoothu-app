import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/preview_letter_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';

class PreviewLetterPage extends StatelessWidget {
  const PreviewLetterPage({super.key, required this.draft});

  final LetterDraft draft;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PreviewLetterCubit>(),
      child: _PreviewView(draft: draft),
    );
  }
}

class _PreviewView extends StatefulWidget {
  const _PreviewView({required this.draft});

  final LetterDraft draft;

  @override
  State<_PreviewView> createState() => _PreviewViewState();
}

class _PreviewViewState extends State<_PreviewView> {
  bool _successHandled = false;

  Future<void> _confirmAndSend() async {
    final cubit = context.read<PreviewLetterCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Send this letter?',
      message:
          'Your letter will be sealed and sent privately to ${widget.draft.recipientDisplayName}.',
      confirmLabel: 'Seal & send',
      icon: Icons.mark_email_read_outlined,
    );
    if (confirmed && mounted) {
      await cubit.send(widget.draft);
    }
  }

  Future<void> _handleSuccess(PreviewLetterState state) async {
    if (_successHandled || !mounted) return;
    _successHandled = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.blush,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.favorite_rounded,
            color: AppColors.rose,
            size: 30,
          ),
        ),
        title: const Text('Your letter is on its way'),
        content: Text(
          'Sealed with care for @${widget.draft.recipientUsername}. They will feel it in their inbox soon.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('See sent letters'),
          ),
        ],
      ),
    );

    if (mounted) context.go('/sent');
  }

  @override
  Widget build(BuildContext context) {
    final theme = LetterThemes.byId(widget.draft.themeId);
    final senderName = context.read<SessionCubit>().state.profile?.displayName;

    return BlocConsumer<PreviewLetterCubit, PreviewLetterState>(
      listenWhen: (previous, current) =>
          current.status.isSuccess || current.errorMessage != null,
      listener: (context, state) {
        if (state.status.isSuccess) {
          _handleSuccess(state);
        } else if (state.errorMessage != null) {
          context.showErrorSnack(state.errorMessage!);
        }
      },
      builder: (context, state) {
        return PopScope(
          canPop: !state.isSending,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Preview'),
              leading: IconButton(
                onPressed: state.isSending
                    ? null
                    : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: AppButton(
                label: 'Seal & send',
                icon: Icons.send_rounded,
                isLoading: state.isSending,
                onPressed: _confirmAndSend,
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.visibility_outlined,
                            size: 17,
                            color: AppColors.rose,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'This is how your letter will look',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    LetterPaper(
                      title: widget.draft.title,
                      content: widget.draft.content,
                      theme: theme,
                      senderName: senderName,
                      recipientName: widget.draft.recipientDisplayName,
                      date: DateTime.now(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Private to @${widget.draft.recipientUsername}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      AppInlineError(message: state.errorMessage!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
