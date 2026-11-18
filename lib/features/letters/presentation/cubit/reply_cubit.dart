import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

class ReplyState extends Equatable {
  const ReplyState({
    this.status = FormStatus.idle,
    this.title = '',
    this.content = '',
    this.themeId = 'classic',
    this.errorMessage,
    this.sentLetter,
    this.original,
    this.recipientName = '',
  });

  final FormStatus status;
  final String title;
  final String content;
  final String themeId;
  final String? errorMessage;
  final Letter? sentLetter;
  final Letter? original;
  final String recipientName;

  bool get isSending => status == FormStatus.submitting;

  ReplyState copyWith({
    FormStatus? status,
    String? title,
    String? content,
    String? themeId,
    String? errorMessage,
    Letter? sentLetter,
    Letter? original,
    String? recipientName,
    bool clearError = false,
  }) => ReplyState(
    status: status ?? this.status,
    title: title ?? this.title,
    content: content ?? this.content,
    themeId: themeId ?? this.themeId,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    sentLetter: sentLetter ?? this.sentLetter,
    original: original ?? this.original,
    recipientName: recipientName ?? this.recipientName,
  );

  @override
  List<Object?> get props => [
    status,
    title,
    content,
    themeId,
    errorMessage,
    sentLetter,
    original,
    recipientName,
  ];
}

@injectable
class ReplyCubit extends Cubit<ReplyState> {
  ReplyCubit(this._replyToLetter) : super(const ReplyState());

  final ReplyToLetter _replyToLetter;
  String? _recipientId;
  String? _recipientUsername;
  String? _recipientDisplayName;
  String? _recipientAvatarUrl;
  String? _originalId;

  void init(Letter original, String currentUserId) {
    final other = original.otherParty(currentUserId);
    if (other == null) {
      emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: 'The other person in this conversation is unavailable.',
        ),
      );
      return;
    }

    _recipientId = other.id;
    _recipientUsername = other.username;
    _recipientDisplayName = other.displayName;
    _recipientAvatarUrl = other.avatarUrl;
    _originalId = original.id;

    final replyTitle = original.title.startsWith('Re: ')
        ? original.title
        : 'Re: ${original.title}';

    emit(
      ReplyState(
        title: replyTitle.length > 100
            ? replyTitle.substring(0, 100)
            : replyTitle,
        themeId: LetterThemes.byId(original.themeId).id,
        original: original,
        recipientName: other.displayName,
      ),
    );
  }

  void setTitle(String title) =>
      emit(state.copyWith(title: title, clearError: true));

  void setContent(String content) =>
      emit(state.copyWith(content: content, clearError: true));

  void setTheme(String themeId) => emit(
    state.copyWith(themeId: LetterThemes.byId(themeId).id, clearError: true),
  );

  Future<void> send() async {
    if (state.isSending || state.status == FormStatus.success) return;

    final titleError = Validators.letterTitle(state.title);
    final contentError = Validators.letterContent(state.content);
    final original = state.original;
    if (titleError != null || contentError != null) {
      emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: titleError ?? contentError,
        ),
      );
      return;
    }
    if (original == null ||
        _recipientId == null ||
        _recipientUsername == null ||
        _recipientDisplayName == null ||
        _originalId == null) {
      emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: 'This reply could not be prepared. Please try again.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: FormStatus.submitting, clearError: true));

    final result = await _replyToLetter(
      original: original,
      title: state.title.trim(),
      content: state.content.trim(),
      themeId: state.themeId,
      recipientId: _recipientId!,
      recipientUsername: _recipientUsername!,
      recipientDisplayName: _recipientDisplayName!,
      recipientAvatarUrl: _recipientAvatarUrl,
    );

    if (isClosed) return;
    result.fold(
      onSuccess: (letter) =>
          emit(state.copyWith(status: FormStatus.success, sentLetter: letter)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
