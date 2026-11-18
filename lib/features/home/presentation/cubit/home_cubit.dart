import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';
import 'package:thoothu/features/home/domain/usecases/get_home_summary.dart';

class HomeState extends Equatable {
  const HomeState({
    this.status = FormStatus.idle,
    this.summary = const HomeSummary.empty(),
    this.errorMessage,
  });

  final FormStatus status;
  final HomeSummary summary;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, summary, errorMessage];
}

@injectable
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._getHomeSummary, this._letterEvents)
    : super(const HomeState()) {
    _subscription = _letterEvents.changes.listen((_) => refresh(silent: true));
  }

  final GetHomeSummary _getHomeSummary;
  final LetterEvents _letterEvents;
  StreamSubscription<void>? _subscription;
  bool _loading = false;

  Future<void> load() async {
    if (state.status == FormStatus.idle) {
      emit(const HomeState(status: FormStatus.submitting));
    }
    await _fetch(showLoading: true);
  }

  Future<void> refresh({bool silent = false}) async {
    await _fetch(showLoading: !silent);
  }

  Future<void> _fetch({required bool showLoading}) async {
    if (_loading) return;
    _loading = true;
    if (showLoading && state.summary.recentReceived.isEmpty) {
      emit(HomeState(status: FormStatus.submitting, summary: state.summary));
    }

    final result = await _getHomeSummary();
    _loading = false;
    if (isClosed) return;

    result.fold(
      onSuccess: (summary) =>
          emit(HomeState(status: FormStatus.success, summary: summary)),
      onFailure: (failure) {
        if (state.summary.recentReceived.isEmpty &&
            state.summary.recentSent.isEmpty) {
          emit(
            HomeState(
              status: FormStatus.failure,
              summary: state.summary,
              errorMessage: failure.message,
            ),
          );
        } else {
          emit(
            HomeState(
              status: FormStatus.success,
              summary: state.summary,
              errorMessage: failure.message,
            ),
          );
        }
      },
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(HomeState(status: state.status, summary: state.summary));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
