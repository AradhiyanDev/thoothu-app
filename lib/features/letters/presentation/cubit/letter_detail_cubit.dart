import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

class LetterDetailState extends Equatable {
  const LetterDetailState({
    this.status = FormStatus.idle,
    this.thread,
    this.errorMessage,
    this.wasUnread = false,
    this.currentUserId,
    this.focusedLetterId,
    this.isArchiving = false,
  });

  final FormStatus status;
  final LetterThread? thread;
  final String? errorMessage;

  /// True when this letter was received and had not been read before opening.
  final bool wasUnread;
  final String? currentUserId;
  final String? focusedLetterId;
  final bool isArchiving;

  bool get isLoading => status == FormStatus.submitting;
  bool get hasError => status == FormStatus.failure;

  Letter? get letter {
    final thread = this.thread;
    if (thread == null) return null;
    final focused = focusedLetterId;
    if (focused != null) {
      return thread.find(focused) ?? thread.root;
    }
    return thread.root;
  }

  bool get isArchived => letter?.isArchived ?? false;

  LetterDetailState copyWith({
    FormStatus? status,
    LetterThread? thread,
    String? errorMessage,
    bool clearError = false,
    bool? wasUnread,
    String? currentUserId,
    String? focusedLetterId,
    bool? isArchiving,
  }) => LetterDetailState(
    status: status ?? this.status,
    thread: thread ?? this.thread,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    wasUnread: wasUnread ?? this.wasUnread,
    currentUserId: currentUserId ?? this.currentUserId,
    focusedLetterId: focusedLetterId ?? this.focusedLetterId,
    isArchiving: isArchiving ?? this.isArchiving,
  );

  @override
  List<Object?> get props => [
    status,
    thread,
    errorMessage,
    wasUnread,
    currentUserId,
    focusedLetterId,
    isArchiving,
  ];
}

@injectable
class LetterDetailCubit extends Cubit<LetterDetailState> {
  LetterDetailCubit(this._getThread, this._openLetter, this._archiveLetter)
    : super(const LetterDetailState());

  final GetLetterThread _getThread;
  final OpenLetter _openLetter;
  final ArchiveLetter _archiveLetter;
  String? _letterId;

  Future<void> load(String letterId, String currentUserId) async {
    _letterId = letterId;
    emit(const LetterDetailState(status: FormStatus.submitting));

    final result = await _getThread(letterId);
    if (isClosed) return;

    result.fold(
      onSuccess: (thread) {
        final target = thread.find(letterId) ?? thread.root;
        emit(
          LetterDetailState(
            status: FormStatus.success,
            thread: thread,
            // Important: loading the screen never marks the letter as read.
            // That happens only after the envelope-opening gesture.
            wasUnread: target.isRecipient(currentUserId) && !target.isRead,
            currentUserId: currentUserId,
            focusedLetterId: letterId,
          ),
        );
      },
      onFailure: (failure) => emit(
        LetterDetailState(
          status: FormStatus.failure,
          errorMessage: failure.message,
          currentUserId: currentUserId,
          focusedLetterId: letterId,
        ),
      ),
    );
  }

  /// Records opened_at + read_at exactly once, after the recipient actually
  /// opens the envelope.
  Future<bool> openLetter() async {
    final letterId = _letterId;
    final thread = state.thread;
    final userId = state.currentUserId;
    if (letterId == null || thread == null || userId == null) return false;

    final target = thread.find(letterId) ?? thread.root;
    if (!target.isRecipient(userId) || target.isRead) {
      if (state.wasUnread) {
        emit(state.copyWith(wasUnread: false));
      }
      return false;
    }

    emit(state.copyWith(clearError: true));
    final result = await _openLetter(letterId);
    if (isClosed) return false;

    return result.fold(
      onSuccess: (opened) {
        emit(
          state.copyWith(
            thread: thread.replace(opened),
            wasUnread: false,
            clearError: true,
          ),
        );
        return true;
      },
      onFailure: (failure) {
        // The letter stays readable locally; the receipt can be retried.
        emit(state.copyWith(wasUnread: false, errorMessage: failure.message));
        return false;
      },
    );
  }

  Future<bool> archive({required bool archived}) async {
    final letter = state.letter;
    final thread = state.thread;
    if (letter == null || thread == null || state.isArchiving) return false;

    emit(state.copyWith(isArchiving: true, clearError: true));
    final result = await _archiveLetter(letter.id, archived: archived);
    if (isClosed) return false;

    return result.fold(
      onSuccess: (updated) {
        emit(
          state.copyWith(
            thread: thread.replace(updated),
            isArchiving: false,
            clearError: true,
          ),
        );
        return true;
      },
      onFailure: (failure) {
        emit(state.copyWith(isArchiving: false, errorMessage: failure.message));
        return false;
      },
    );
  }

  Future<void> refresh() async {
    final letterId = _letterId;
    final userId = state.currentUserId;
    if (letterId == null || userId == null) return;
    await load(letterId, userId);
  }
}
