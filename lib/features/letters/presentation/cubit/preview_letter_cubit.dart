import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

class PreviewLetterState extends Equatable {
  const PreviewLetterState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.sentLetter,
  });

  final FormStatus status;
  final String? errorMessage;
  final Letter? sentLetter;

  bool get isSending => status == FormStatus.submitting;

  bool get isSent => status == FormStatus.success;

  @override
  List<Object?> get props => [status, errorMessage, sentLetter];
}

@injectable
class PreviewLetterCubit extends Cubit<PreviewLetterState> {
  PreviewLetterCubit(this._sendLetter, {this._sendDraft})
    : super(const PreviewLetterState());

  final SendLetter _sendLetter;
  final SendLetterDraft? _sendDraft;

  Future<void> send(LetterDraft draft) async {
    // A second tap while sending, or after success, must never send twice.
    if (state.isSending || state.isSent) return;
    emit(const PreviewLetterState(status: FormStatus.submitting));

    final draftId = draft.draftId;
    final result = draftId != null && _sendDraft != null
        ? await _sendDraft(draftId)
        : await _sendLetter(draft);
    if (isClosed) return;

    result.fold(
      onSuccess: (letter) => emit(
        PreviewLetterState(status: FormStatus.success, sentLetter: letter),
      ),
      onFailure: (failure) => emit(
        PreviewLetterState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
