import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/theme/letter_templates.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/utils/debouncer.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:uuid/uuid.dart';

class ComposeLetterState extends Equatable {
  const ComposeLetterState({
    this.recipient,
    this.title = '',
    this.content = '',
    this.themeId = 'classic',
    this.templateId,
    this.errorMessage,
    this.draftId,
    this.attachments = const [],
    this.status = FormStatus.idle,
    this.saveStatus = FormStatus.idle,
    this.lastSavedAt,
    this.isDirty = false,
    this.isUploadingAttachment = false,
    this.autosaveFailed = false,
  });

  final UserProfile? recipient;
  final String title;
  final String content;
  final String themeId;
  final String? templateId;
  final String? errorMessage;

  /// Set once the letter exists as a server-side draft.
  final String? draftId;
  final List<LetterAttachment> attachments;

  /// Sending status. Preview/send flows use this state.
  final FormStatus status;
  final FormStatus saveStatus;
  final DateTime? lastSavedAt;
  final bool isDirty;
  final bool isUploadingAttachment;
  final bool autosaveFailed;

  bool get canPreview =>
      recipient != null && title.trim().isNotEmpty && content.trim().isNotEmpty;

  bool get isSavingDraft => saveStatus == FormStatus.submitting;

  bool get isSending => status == FormStatus.submitting;

  bool get hasContent => title.trim().isNotEmpty || content.trim().isNotEmpty;

  bool get canAddAttachments => attachments.length < 4;

  ComposeLetterState copyWith({
    UserProfile? recipient,
    String? title,
    String? content,
    String? themeId,
    String? templateId,
    String? errorMessage,
    bool clearError = false,
    bool clearRecipient = false,
    bool clearTemplate = false,
    bool clearDraftId = false,
    String? draftId,
    List<LetterAttachment>? attachments,
    FormStatus? status,
    FormStatus? saveStatus,
    DateTime? lastSavedAt,
    bool? isDirty,
    bool? isUploadingAttachment,
    bool? autosaveFailed,
  }) => ComposeLetterState(
    recipient: clearRecipient ? null : recipient ?? this.recipient,
    title: title ?? this.title,
    content: content ?? this.content,
    themeId: themeId ?? this.themeId,
    templateId: clearTemplate ? null : templateId ?? this.templateId,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    draftId: clearDraftId ? null : draftId ?? this.draftId,
    attachments: attachments ?? this.attachments,
    status: status ?? this.status,
    saveStatus: saveStatus ?? this.saveStatus,
    lastSavedAt: lastSavedAt ?? this.lastSavedAt,
    isDirty: isDirty ?? this.isDirty,
    isUploadingAttachment: isUploadingAttachment ?? this.isUploadingAttachment,
    autosaveFailed: autosaveFailed ?? this.autosaveFailed,
  );

  @override
  List<Object?> get props => [
    recipient,
    title,
    content,
    themeId,
    templateId,
    errorMessage,
    draftId,
    attachments,
    status,
    saveStatus,
    lastSavedAt,
    isDirty,
    isUploadingAttachment,
    autosaveFailed,
  ];
}

@injectable
class ComposeLetterCubit extends Cubit<ComposeLetterState> {
  ComposeLetterCubit({
    this._saveDraft,
    this._sendDraft,
    this._uploadAttachment,
    this._removeAttachment,
    this._deleteDraft,
    this._getLetter,
  }) : super(const ComposeLetterState());

  final SaveLetterDraft? _saveDraft;
  final SendLetterDraft? _sendDraft;
  final UploadLetterAttachment? _uploadAttachment;
  final RemoveLetterAttachment? _removeAttachment;
  final DeleteLetterDraft? _deleteDraft;
  final GetLetter? _getLetter;
  final Debouncer _autosave = Debouncer(
    delay: const Duration(milliseconds: 900),
  );

  final String _clientToken = const Uuid().v4();
  int _editVersion = 0;
  bool _saving = false;
  bool _saveAgain = false;

  // ---------------------------------------------------------------------------
  // Draft fields
  // ---------------------------------------------------------------------------

  void setRecipient(UserProfile recipient) {
    emit(state.copyWith(recipient: recipient, clearError: true));
  }

  void clearRecipient() {
    emit(state.copyWith(clearRecipient: true, clearError: true));
  }

  void setTitle(String title) {
    _editVersion++;
    emit(state.copyWith(title: title, isDirty: true, clearError: true));
    _scheduleAutosave();
  }

  void setContent(String content) {
    _editVersion++;
    emit(state.copyWith(content: content, isDirty: true, clearError: true));
    _scheduleAutosave();
  }

  void setTheme(String themeId) {
    emit(
      state.copyWith(
        themeId: LetterThemes.byId(themeId).id,
        isDirty: true,
        clearError: true,
      ),
    );
    _scheduleAutosave();
  }

  /// Applies a writing prompt. The caller decides whether replacing existing
  /// content is acceptable; this method only fills an empty letter.
  void applyTemplate(LetterTemplate template, {bool replaceContent = false}) {
    final shouldFill = replaceContent || state.content.trim().isEmpty;
    _editVersion++;
    emit(
      state.copyWith(
        templateId: template.id,
        content: shouldFill ? template.body : state.content,
        isDirty: true,
        clearError: true,
      ),
    );
    _scheduleAutosave();
  }

  void clearTemplate() {
    emit(state.copyWith(clearTemplate: true, isDirty: true));
    _scheduleAutosave();
  }

  void clearError() {
    if (state.errorMessage != null) emit(state.copyWith(clearError: true));
  }

  /// Rehydrates a saved draft row into the compose form.
  Future<bool> loadDraft(String draftId) async {
    final getLetter = _getLetter;
    if (getLetter == null) {
      emit(state.copyWith(errorMessage: 'Drafts are unavailable right now.'));
      return false;
    }

    emit(state.copyWith(saveStatus: FormStatus.submitting, clearError: true));
    final result = await getLetter(draftId);
    if (isClosed) return false;

    return result.fold(
      onSuccess: (letter) {
        final participant = letter.recipient;
        final recipient = participant == null
            ? null
            : UserProfile(
                id: participant.id,
                username: participant.username,
                fullName: participant.fullName,
                avatarUrl: participant.avatarUrl,
                createdAt: null,
                updatedAt: null,
              );
        _editVersion++;
        emit(
          ComposeLetterState(
            recipient: recipient,
            title: letter.title,
            content: letter.content,
            themeId: letter.themeId,
            templateId: letter.templateId,
            draftId: letter.id,
            attachments: letter.attachments,
            saveStatus: FormStatus.success,
            lastSavedAt: letter.updatedAt ?? letter.createdAt,
          ),
        );
        return true;
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            saveStatus: FormStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  LetterDraft? buildDraft() {
    final recipient = state.recipient;
    if (recipient == null) {
      emit(state.copyWith(errorMessage: 'Choose someone to write to.'));
      return null;
    }

    final titleError = Validators.letterTitle(state.title);
    if (titleError != null) {
      emit(state.copyWith(errorMessage: titleError));
      return null;
    }
    final contentError = Validators.letterContent(state.content);
    if (contentError != null) {
      emit(state.copyWith(errorMessage: contentError));
      return null;
    }

    return _draftPayload(
      recipient: recipient,
      title: state.title.trim(),
      content: state.content.trim(),
    );
  }

  LetterDraft? _draftPayload({
    UserProfile? recipient,
    String? title,
    String? content,
  }) {
    final target = recipient ?? state.recipient;
    if (target == null) return null;
    return LetterDraft(
      recipientId: target.id,
      recipientUsername: target.username,
      recipientDisplayName: target.displayName,
      recipientAvatarUrl: target.avatarUrl,
      title: title ?? state.title,
      content: content ?? state.content,
      themeId: state.themeId,
      draftId: state.draftId,
      templateId: state.templateId,
      clientToken: _clientToken,
      attachments: state.attachments,
    );
  }

  // ---------------------------------------------------------------------------
  // Autosave
  // ---------------------------------------------------------------------------

  void _scheduleAutosave() {
    if (_saveDraft == null || state.status == FormStatus.success) return;
    _autosave.run(() {
      unawaited(saveDraftNow(silent: true));
    });
  }

  /// Explicit save from the "Save draft" button.
  Future<bool> saveDraftNow({
    bool silent = false,
    bool allowEmpty = false,
  }) async {
    final saveDraft = _saveDraft;
    if (saveDraft == null) return false;
    if (state.status == FormStatus.success) return false;
    if (state.recipient == null) {
      if (!silent) {
        emit(
          state.copyWith(
            errorMessage: 'Connect with your partner before saving a draft.',
          ),
        );
      }
      return false;
    }
    if (!allowEmpty && !state.hasContent && state.draftId == null) {
      return false;
    }

    if (_saving) {
      _saveAgain = true;
      return false;
    }
    _saving = true;
    _autosave.cancel();

    final version = _editVersion;
    if (!silent) {
      emit(state.copyWith(saveStatus: FormStatus.submitting, clearError: true));
    }

    final payload = _draftPayload();
    if (payload == null) {
      _saving = false;
      return false;
    }

    final result = await saveDraft(payload);
    _saving = false;
    if (isClosed) return false;

    if (result.isSuccess) {
      final letter = result.dataOrNull!;
      emit(
        state.copyWith(
          draftId: letter.id,
          saveStatus: FormStatus.success,
          lastSavedAt: letter.updatedAt ?? DateTime.now(),
          isDirty: _editVersion != version,
          autosaveFailed: false,
          attachments: _mergeAttachments(state.attachments, letter.attachments),
          clearError: !silent,
        ),
      );
      if (_saveAgain) {
        _saveAgain = false;
        unawaited(saveDraftNow(silent: true));
      }
      return true;
    }

    if (!silent) {
      emit(
        state.copyWith(
          saveStatus: FormStatus.failure,
          errorMessage: result.failureOrNull?.message,
        ),
      );
    } else {
      emit(state.copyWith(autosaveFailed: true));
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Attachments
  // ---------------------------------------------------------------------------

  /// Uploads one selected image to the draft. The draft is created first when
  /// this is the person's first attachment.
  Future<bool> addAttachment(PendingLetterAttachment pending) async {
    final upload = _uploadAttachment;
    if (upload == null) {
      emit(
        state.copyWith(errorMessage: 'Attachments are unavailable right now.'),
      );
      return false;
    }
    if (!state.canAddAttachments) {
      emit(
        state.copyWith(
          errorMessage: 'You can attach up to four photos to a letter.',
        ),
      );
      return false;
    }

    final hasDraft = await ensureDraft();
    final draftId = state.draftId;
    if (!hasDraft || draftId == null || isClosed) return false;

    emit(state.copyWith(isUploadingAttachment: true, clearError: true));
    final result = await upload(letterId: draftId, attachment: pending);
    if (isClosed) return false;

    return result.fold(
      onSuccess: (attachment) {
        emit(
          state.copyWith(
            attachments: [...state.attachments, attachment],
            isUploadingAttachment: false,
            lastSavedAt: DateTime.now(),
          ),
        );
        return true;
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            isUploadingAttachment: false,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> removeAttachment(LetterAttachment attachment) async {
    final remove = _removeAttachment;
    if (remove == null) return false;

    final result = await remove(attachment);
    if (isClosed) return false;
    return result.fold(
      onSuccess: (_) {
        emit(
          state.copyWith(
            attachments: state.attachments
                .where((item) => item.id != attachment.id)
                .toList(),
            clearError: true,
          ),
        );
        return true;
      },
      onFailure: (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
    );
  }

  /// Creates the server-side draft when needed. Returns true when a draft id is
  /// available.
  Future<bool> ensureDraft() async {
    if (state.draftId != null) return true;
    return saveDraftNow(silent: true, allowEmpty: true);
  }

  Future<bool> deleteDraft() async {
    final delete = _deleteDraft;
    final draftId = state.draftId;
    if (delete == null || draftId == null) return false;

    _autosave.cancel();
    final result = await delete(draftId);
    if (isClosed) return false;
    if (result.isSuccess) {
      emit(
        state.copyWith(
          clearDraftId: true,
          saveStatus: FormStatus.success,
          isDirty: false,
        ),
      );
      return true;
    }
    emit(state.copyWith(errorMessage: result.failureOrNull?.message));
    return false;
  }

  /// Used by the preview screen to send a saved draft.
  Future<Letter?> sendSavedDraft() async {
    final send = _sendDraft;
    final draftId = state.draftId;
    if (send == null || draftId == null) return null;
    if (state.isSending || state.status == FormStatus.success) return null;

    emit(state.copyWith(status: FormStatus.submitting, clearError: true));
    final result = await send(draftId);
    if (isClosed) return null;

    return result.fold(
      onSuccess: (letter) {
        emit(state.copyWith(status: FormStatus.success));
        return letter;
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: FormStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return null;
      },
    );
  }

  List<LetterAttachment> _mergeAttachments(
    List<LetterAttachment> local,
    List<LetterAttachment> remote,
  ) {
    final byId = {for (final attachment in remote) attachment.id: attachment};
    for (final attachment in local) {
      byId.putIfAbsent(attachment.id, () => attachment);
    }
    return byId.values.toList();
  }

  @override
  Future<void> close() async {
    _autosave.cancel();
    return super.close();
  }
}
