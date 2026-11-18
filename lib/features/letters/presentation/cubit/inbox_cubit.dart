import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';
import 'package:thoothu/features/letters/presentation/cubit/letters_list_cubit.dart';

@injectable
class InboxCubit extends LettersListCubit {
  InboxCubit(this._getInbox, LetterEvents letterEvents) : super(letterEvents);

  final GetInbox _getInbox;

  @override
  Future<Result<List<Letter>>> fetchPage(int page) =>
      _getInbox(page: page, pageSize: pageSize);
}

@injectable
class SentLettersCubit extends LettersListCubit {
  SentLettersCubit(this._getSentLetters, LetterEvents letterEvents)
    : super(letterEvents);

  final GetSentLetters _getSentLetters;

  @override
  Future<Result<List<Letter>>> fetchPage(int page) =>
      _getSentLetters(page: page, pageSize: pageSize);
}
