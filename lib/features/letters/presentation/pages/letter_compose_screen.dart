import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_templates.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/utils/letter_attachment_picker.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/letters/presentation/cubit/compose_letter_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_attachments_view.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class LetterComposeScreen extends StatefulWidget {
  const LetterComposeScreen({super.key, this.draftId, this.initialRecipient});

  final String? draftId;
  final UserProfile? initialRecipient;

  @override
  State<LetterComposeScreen> createState() => _LetterComposeScreenState();
}

class _LetterComposeScreenState extends State<LetterComposeScreen> {
  late final ComposeLetterCubit _cubit;
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  bool _loading = false;
  bool _partnerLoading = false;
  bool _allowPop = false;
  bool _suppressFieldSync = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    _cubit = getIt<ComposeLetterCubit>();
    _titleController.addListener(_onTitleChanged);
    _contentController.addListener(_onContentChanged);

    if (widget.draftId != null) {
      _loadDraft(widget.draftId!);
    } else if (widget.initialRecipient != null) {
      _cubit.setRecipient(widget.initialRecipient!);
    } else {
      setState(() => _partnerLoading = true);
      _loadPartner();
    }
  }

  Future<void> _loadPartner() async {
    final result = await getIt<GetMyPartner>()();
    if (!mounted) return;
    result.fold(
      onSuccess: (partner) {
        if (partner != null) _cubit.setRecipient(partner);
      },
      onFailure: (failure) => context.showErrorSnack(failure.message),
    );
    if (mounted) setState(() => _partnerLoading = false);
  }

  Future<void> _loadDraft(String id) async {
    setState(() => _loading = true);
    final loaded = await _cubit.loadDraft(id);
    if (!mounted) return;
    if (loaded) {
      _setFieldsFromState(_cubit.state.title, _cubit.state.content);
    } else {
      context.showErrorSnack('That draft could not be opened.');
    }
    setState(() => _loading = false);
  }

  void _setFieldsFromState(String title, String content) {
    _suppressFieldSync = true;
    _titleController.value = TextEditingValue(
      text: title,
      selection: TextSelection.collapsed(offset: title.length),
    );
    _contentController.value = TextEditingValue(
      text: content,
      selection: TextSelection.collapsed(offset: content.length),
    );
    _suppressFieldSync = false;
  }

  void _onTitleChanged() {
    if (_suppressFieldSync) return;
    _cubit.setTitle(_titleController.text);
  }

  void _onContentChanged() {
    if (_suppressFieldSync) return;
    _cubit.setContent(_contentController.text);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _contentController.removeListener(_onContentChanged);
    _titleController.dispose();
    _contentController.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _saveDraft() async {
    FocusScope.of(context).unfocus();
    final saved = await _cubit.saveDraftNow();
    if (!mounted) return;
    if (saved) {
      context.showSuccessSnack('Draft saved. You can finish it anytime.');
    } else if (!_cubit.state.hasContent) {
      context.showInfoSnack('Write a little something before saving.');
    }
  }

  Future<void> _preview() async {
    FocusScope.of(context).unfocus();
    final cubit = _cubit;
    final initialDraft = cubit.buildDraft();
    if (initialDraft == null) {
      final error = cubit.state.errorMessage;
      if (error != null) context.showErrorSnack(error);
      return;
    }

    // Persist the latest words first so the preview and the sent letter match.
    await cubit.saveDraftNow(silent: true);
    if (!mounted) return;

    final prepared = cubit.buildDraft();
    if (prepared == null) {
      final error = cubit.state.errorMessage;
      if (error != null) context.showErrorSnack(error);
      return;
    }

    await context.push(AppRoutes.writePreview, extra: prepared);
  }

  Future<void> _deleteDraft() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this draft?',
      message: 'Your words in this draft will be gone for good.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    final deleted = await _cubit.deleteDraft();
    if (!mounted) return;
    if (deleted) {
      context.showSuccessSnack('Draft deleted.');
      _allowPop = true;
      context.pop();
    }
  }

  Future<void> _addAttachments() async {
    final remaining = 4 - _cubit.state.attachments.length;
    if (remaining <= 0) {
      context.showInfoSnack('You can add up to four photos.');
      return;
    }

    try {
      final picked = await LetterAttachmentPicker.pick(maxCount: remaining);
      if (picked.isEmpty || !mounted) return;
      for (final attachment in picked) {
        final added = await _cubit.addAttachment(attachment);
        if (!mounted) return;
        if (!added) break;
      }
    } catch (error) {
      if (mounted) {
        final message = error is ValidationFailure
            ? error.message
            : 'That image could not be added. Please try another one.';
        context.showErrorSnack(message);
      }
    }
  }

  Future<void> _pickTemplate() async {
    final template = await showModalBottomSheet<LetterTemplate>(
      context: context,
      backgroundColor: AppColors.parchment,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) =>
          _TemplateSheet(selectedId: _cubit.state.templateId),
    );
    if (template == null || !mounted) return;

    var replace = false;
    if (_cubit.state.content.trim().isNotEmpty) {
      replace = await showConfirmDialog(
        context,
        title: 'Start from this letter?',
        message:
            'This will replace what you have already written with “${template.name}”.',
        confirmLabel: 'Replace my words',
        destructive: true,
        icon: Icons.auto_fix_high_outlined,
      );
      if (!replace || !mounted) return;
    }

    _cubit.applyTemplate(template, replaceContent: replace);
    _setFieldsFromState(_cubit.state.title, _cubit.state.content);
  }

  Future<void> _pickTheme() async {
    final theme = await showModalBottomSheet<LetterThemeOption>(
      context: context,
      backgroundColor: AppColors.parchment,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => _ThemeSheet(selectedId: _cubit.state.themeId),
    );
    if (theme != null && mounted) _cubit.setTheme(theme.id);
  }

  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop) return;
    final state = _cubit.state;
    if (!state.isDirty || _dialogOpen || state.isSending) {
      if (!state.isDirty) _leave();
      return;
    }

    _dialogOpen = true;
    final action = await showDialog<_LeaveAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keep this letter?'),
        content: const Text(
          'Your words have not finished saving. Save them as a draft before leaving?',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_LeaveAction.cancel),
            child: const Text('Keep writing'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_LeaveAction.discard),
            child: const Text(
              'Discard',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(_LeaveAction.save),
            child: const Text('Save draft'),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;

    switch (action) {
      case _LeaveAction.save:
        final saved = await _cubit.saveDraftNow(silent: true);
        if (!mounted) return;
        if (saved) {
          _leave();
        } else {
          context.showErrorSnack(
            'The draft could not be saved. Please check your connection.',
          );
        }
      case _LeaveAction.discard:
        _leave();
      case _LeaveAction.cancel:
      case null:
        return;
    }
  }

  void _leave() {
    if (!mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        context.go(AppRoutes.lettersTab('sent'));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<ComposeLetterCubit, ComposeLetterState>(
        listenWhen: (previous, current) =>
            current.errorMessage != null &&
            previous.errorMessage != current.errorMessage,
        listener: (context, state) {
          context.showErrorSnack(state.errorMessage!);
          _cubit.clearError();
        },
        builder: (context, state) {
          return PopScope(
            canPop: _allowPop || !state.isDirty,
            onPopInvokedWithResult: _handlePop,
            child: Scaffold(
              backgroundColor: AppColors.parchment,
              appBar: AppBar(
                title: Text(
                  widget.draftId == null ? 'Write a letter' : 'Your draft',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Writing prompt',
                    onPressed: _pickTemplate,
                    icon: const Icon(
                      Icons.auto_awesome_outlined,
                      color: AppColors.ink,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add a photo',
                    onPressed: state.canAddAttachments ? _addAttachments : null,
                    icon: state.isUploadingAttachment
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.rose,
                            ),
                          )
                        : const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.ink,
                          ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz_rounded),
                    onSelected: (value) {
                      if (value == 'theme') _pickTheme();
                      if (value == 'delete') _deleteDraft();
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'theme',
                        child: Text('Paper style'),
                      ),
                      if (state.draftId != null)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Delete draft',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              bottomNavigationBar: _ComposeBottomBar(
                state: state,
                onSave: _saveDraft,
                onPreview: _preview,
              ),
              body: SafeArea(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppColors.rose),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              constraints: const BoxConstraints(minHeight: 460),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFDF8),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFEFE4D6),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0E5E2A34),
                                    blurRadius: 18,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                20,
                                22,
                                26,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _RecipientLine(
                                    recipient: state.recipient,
                                    isLoading: _partnerLoading,
                                  ),
                                  const SizedBox(height: 18),
                                  TextField(
                                    controller: _titleController,
                                    maxLength: 100,
                                    style: GoogleFonts.caveat(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.burgundy,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Give this letter a title…',
                                      hintStyle: TextStyle(
                                        color: Color(0xFFB5A69B),
                                        fontStyle: FontStyle.italic,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      counterText: '',
                                    ),
                                  ),
                                  const Divider(
                                    color: Color(0xFFEFE4D6),
                                    height: 18,
                                  ),
                                  TextField(
                                    controller: _contentController,
                                    maxLines: null,
                                    minLines: 12,
                                    maxLength: 10000,
                                    style: GoogleFonts.caveat(
                                      fontSize: 21,
                                      color: const Color(0xFF3B2A2A),
                                      height: 1.5,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Pour your heart out here…',
                                      hintStyle: TextStyle(
                                        color: Color(0xFFB5A69B),
                                        fontStyle: FontStyle.italic,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      counterText: '',
                                    ),
                                  ),
                                  if (state.templateId != null)
                                    _TemplateBadge(
                                      template: LetterTemplates.byId(
                                        state.templateId,
                                      ),
                                      onClear: () {
                                        _cubit.clearTemplate();
                                      },
                                    ),
                                  LetterAttachmentsView(
                                    attachments: state.attachments,
                                    onRemove: _cubit.removeAttachment,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _ThemeStrip(
                              selectedId: state.themeId,
                              onSelected: _cubit.setTheme,
                              onMore: _pickTheme,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _LeaveAction { save, discard, cancel }

class _RecipientLine extends StatelessWidget {
  const _RecipientLine({this.recipient, this.isLoading = false});

  final UserProfile? recipient;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const AppShimmerBox(height: 44, radius: 12);
    }

    if (recipient == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.blush,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.link_off_rounded, size: 17, color: AppColors.rose),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Connect with your partner before sending a letter.',
                style: TextStyle(fontSize: 12, color: AppColors.deepRose),
              ),
            ),
            TextButton(
              onPressed: () => context.push(AppRoutes.connectPartner),
              child: const Text('Connect'),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        AppAvatar(
          imageUrl: recipient!.avatarUrl,
          initials: recipient!.initials,
          size: 32,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To ${recipient!.displayName}',
                style: GoogleFonts.caveat(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: AppColors.burgundy,
                ),
              ),
              Text(
                'Only the two of you can read this',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.lock_outline_rounded,
          size: 15,
          color: AppColors.muted,
        ),
      ],
    );
  }
}

class _TemplateBadge extends StatelessWidget {
  const _TemplateBadge({required this.template, required this.onClear});

  final LetterTemplate? template;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (template == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InputChip(
        avatar: const Icon(
          Icons.auto_awesome_outlined,
          size: 14,
          color: AppColors.rose,
        ),
        label: Text(template!.name),
        labelStyle: const TextStyle(fontSize: 11, color: AppColors.deepRose),
        backgroundColor: AppColors.blush,
        side: const BorderSide(color: AppColors.petal),
        onDeleted: onClear,
        deleteIconColor: AppColors.rose,
      ),
    );
  }
}

class _ComposeBottomBar extends StatelessWidget {
  const _ComposeBottomBar({
    required this.state,
    required this.onSave,
    required this.onPreview,
  });

  final ComposeLetterState state;
  final VoidCallback onSave;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final status = _statusText();
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        decoration: const BoxDecoration(
          color: AppColors.parchment,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  state.isSavingDraft
                      ? Icons.cloud_upload_outlined
                      : state.autosaveFailed
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_done_outlined,
                  size: 13,
                  color: state.autosaveFailed
                      ? AppColors.error
                      : AppColors.muted,
                ),
                const SizedBox(width: 5),
                Text(
                  status,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: state.autosaveFailed
                        ? AppColors.error
                        : AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.isSavingDraft ? null : onSave,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: AppColors.rose),
                      foregroundColor: AppColors.rose,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text('Save draft'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: state.canPreview ? onPreview : null,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Preview'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: AppColors.burgundy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusText() {
    if (state.isSavingDraft) return 'Saving your words…';
    if (state.autosaveFailed) return 'Not saved — check your connection';
    if (state.lastSavedAt != null) {
      return 'Saved ${DateFormatter.relative(state.lastSavedAt!)}';
    }
    if (state.isDirty) return 'Autosave will keep this safe';
    return 'Your words stay private';
  }
}

class _ThemeStrip extends StatelessWidget {
  const _ThemeStrip({
    required this.selectedId,
    required this.onSelected,
    required this.onMore,
  });

  final String selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            'Paper',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          for (final theme in LetterThemes.all) ...[
            GestureDetector(
              onTap: () => onSelected(theme.id),
              child: Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: theme.paperColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.id == selectedId
                        ? AppColors.burgundy
                        : theme.borderColor ?? AppColors.border,
                    width: theme.id == selectedId ? 2.2 : 1,
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          TextButton(
            onPressed: onMore,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Preview styles', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class _TemplateSheet extends StatelessWidget {
  const _TemplateSheet({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Start from a feeling',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'A gentle prompt you can shape into your own words.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: LetterTemplates.all.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final template = LetterTemplates.all[index];
                  final selected = template.id == selectedId;
                  return ListTile(
                    onTap: () => Navigator.of(context).pop(template),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: selected ? AppColors.rose : AppColors.border,
                      ),
                    ),
                    tileColor: selected ? AppColors.blush : AppColors.white,
                    leading: const Icon(
                      Icons.auto_awesome_outlined,
                      color: AppColors.rose,
                      size: 20,
                    ),
                    title: Text(
                      template.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      template.description,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet({required this.selectedId});

  final String selectedId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Paper style', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'The paper your words will live on.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final theme in LetterThemes.all)
              ListTile(
                onTap: () => Navigator.of(context).pop(theme),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.id == selectedId
                        ? AppColors.rose
                        : AppColors.border,
                  ),
                ),
                tileColor: theme.id == selectedId
                    ? AppColors.blush
                    : AppColors.white,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: theme.paperColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: theme.borderColor ?? AppColors.border,
                    ),
                  ),
                ),
                title: Text(
                  theme.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  theme.description,
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
