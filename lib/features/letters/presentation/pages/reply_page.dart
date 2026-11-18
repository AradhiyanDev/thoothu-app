import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/reply_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_theme_selector.dart';

class ReplyPage extends StatelessWidget {
  const ReplyPage({super.key, required this.original});

  final Letter original;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final userId = context.read<SessionCubit>().state.user?.id ?? '';
        return getIt<ReplyCubit>()..init(original, userId);
      },
      child: _ReplyView(original: original),
    );
  }
}

class _ReplyView extends StatefulWidget {
  const _ReplyView({required this.original});

  final Letter original;

  @override
  State<_ReplyView> createState() => _ReplyViewState();
}

class _ReplyViewState extends State<_ReplyView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  bool _successHandled = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<ReplyCubit>().state;
    _titleController = TextEditingController(text: state.title);
    _contentController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) return;
    FocusScope.of(context).unfocus();
    await context.read<ReplyCubit>().send();
  }

  Future<void> _handleSuccess(ReplyState state) async {
    if (_successHandled || !mounted) return;
    _successHandled = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.reply_rounded, color: AppColors.rose, size: 32),
        title: const Text('Your reply is on its way'),
        content: Text(
          'Sent to ${state.recipientName}. The conversation continues.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Back to letter'),
          ),
        ],
      ),
    );

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReplyCubit, ReplyState>(
      listenWhen: (previous, current) =>
          current.status.isSuccess ||
          (current.errorMessage != null &&
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.status.isSuccess) {
          _handleSuccess(state);
        } else if (state.errorMessage != null) {
          context.showErrorSnack(state.errorMessage!);
        }
      },
      builder: (context, state) {
        final theme = LetterThemes.byId(state.themeId);
        final originalTheme = LetterThemes.byId(widget.original.themeId);
        if (state.original == null || state.recipientName.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Reply')),
            body: AppErrorView(
              message:
                  state.errorMessage ?? 'This reply could not be prepared.',
              onRetry: () => Navigator.of(context).pop(),
            ),
          );
        }

        return PopScope(
          canPop: !state.isSending,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Write a reply'),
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
                label: 'Send reply',
                icon: Icons.send_rounded,
                isLoading: state.isSending,
                onPressed: _send,
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.reply_rounded,
                              color: AppColors.rose,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Replying privately to ${state.recipientName}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'The letter you are replying to',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      LetterPaper(
                        title: widget.original.title,
                        content: widget.original.content,
                        theme: originalTheme,
                        compact: true,
                        showHeader: false,
                        date: widget.original.createdAt,
                      ),
                      const SizedBox(height: 20),
                      AppTextField(
                        controller: _titleController,
                        label: 'Reply title',
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        maxLength: 100,
                        validator: Validators.letterTitle,
                        onChanged: (value) =>
                            context.read<ReplyCubit>().setTitle(value),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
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
                                Icon(
                                  Icons.favorite_rounded,
                                  size: 12,
                                  color: theme.accentColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Your reply · ${DateFormatter.shortDate(DateTime.now())}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: theme.accentColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                            TextFormField(
                              controller: _contentController,
                              minLines: 7,
                              maxLines: 14,
                              maxLength: 10000,
                              keyboardType: TextInputType.multiline,
                              textCapitalization: TextCapitalization.sentences,
                              validator: Validators.letterContent,
                              onChanged: (value) =>
                                  context.read<ReplyCubit>().setContent(value),
                              style: theme.bodyStyle,
                              decoration: InputDecoration(
                                hintText: 'Write back from the heart…',
                                hintStyle: theme.bodyStyle.copyWith(
                                  color: theme.textColor.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                counterStyle: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Reply theme',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      LetterThemeSelector(
                        selectedId: state.themeId,
                        onSelected: (id) =>
                            context.read<ReplyCubit>().setTheme(id),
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
          ),
        );
      },
    );
  }
}
