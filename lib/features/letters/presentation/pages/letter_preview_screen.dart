import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/preview_letter_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_attachments_view.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';

class LetterPreviewScreen extends StatelessWidget {
  const LetterPreviewScreen({super.key, required this.draft});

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
    if (cubit.state.isSending || cubit.state.isSent) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Seal this letter?',
      message:
          'It will be sent privately to ${widget.draft.recipientDisplayName}. Once sealed, your words cannot be edited.',
      confirmLabel: 'Seal & send',
      icon: Icons.mark_email_read_outlined,
    );
    if (confirmed && mounted) {
      await cubit.send(widget.draft);
    }
  }

  Future<void> _handleSuccess() async {
    if (_successHandled || !mounted) return;
    _successHandled = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const _LetterOnItsWayDialog(),
    );
    if (mounted) context.go(AppRoutes.lettersTab('sent'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = LetterThemes.byId(widget.draft.themeId);
    final senderName = context.read<SessionCubit>().state.profile?.displayName;

    return BlocConsumer<PreviewLetterCubit, PreviewLetterState>(
      listenWhen: (previous, current) =>
          current.status == FormStatus.success ||
          (current.errorMessage != null &&
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.status == FormStatus.success) {
          _handleSuccess();
        } else if (state.errorMessage != null) {
          context.showErrorSnack(state.errorMessage!);
        }
      },
      builder: (context, state) {
        if (state.status == FormStatus.failure &&
            state.errorMessage != null &&
            state.sentLetter == null) {
          // Keep the preview visible; the snackbar explains what to retry.
        }

        return PopScope(
          canPop: !state.isSending,
          child: Scaffold(
            backgroundColor: AppColors.parchment,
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
                label: state.isSending ? 'Sealing your letter…' : 'Seal & send',
                icon: Icons.send_rounded,
                isLoading: state.isSending,
                onPressed: state.isSent ? null : _confirmAndSend,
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
                    if (widget.draft.attachments.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      LetterAttachmentsView(
                        attachments: widget.draft.attachments,
                      ),
                    ],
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

class _LetterOnItsWayDialog extends StatefulWidget {
  const _LetterOnItsWayDialog();

  @override
  State<_LetterOnItsWayDialog> createState() => _LetterOnItsWayDialogState();
}

class _LetterOnItsWayDialogState extends State<_LetterOnItsWayDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    // Let the little heart settle before returning to the sent list.
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.ivory,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _controller,
                curve: Curves.elasticOut,
              ),
              child: Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: AppColors.blush,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.rose,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Your letter is on its way',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Sealed with care. You can follow its journey in Sent letters.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
