import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

class ProfileStatsState extends Equatable {
  const ProfileStatsState({
    this.status = FormStatus.idle,
    this.stats = const LetterStats.empty(),
    this.errorMessage,
  });

  final FormStatus status;
  final LetterStats stats;
  final String? errorMessage;

  ProfileStatsState copyWith({
    FormStatus? status,
    LetterStats? stats,
    String? errorMessage,
    bool clearError = false,
  }) => ProfileStatsState(
    status: status ?? this.status,
    stats: stats ?? this.stats,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [status, stats, errorMessage];
}

@injectable
class ProfileStatsCubit extends Cubit<ProfileStatsState> {
  ProfileStatsCubit(this._getLetterStats, this._letterEvents)
    : super(const ProfileStatsState()) {
    _subscription = _letterEvents.changes.listen((_) => refresh());
  }

  final GetLetterStats _getLetterStats;
  final LetterEvents _letterEvents;
  StreamSubscription<void>? _subscription;

  Future<void> refresh() async {
    emit(state.copyWith(status: FormStatus.submitting, clearError: true));
    final result = await _getLetterStats();
    if (isClosed) return;
    result.fold(
      onSuccess: (stats) =>
          emit(ProfileStatsState(status: FormStatus.success, stats: stats)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
