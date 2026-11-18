import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

class LettersListState extends Equatable {
  const LettersListState({
    this.status = FormStatus.idle,
    this.items = const [],
    this.nextPage = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final FormStatus status;
  final List<Letter> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get isInitialLoading => status == FormStatus.submitting && items.isEmpty;
  bool get hasError => status == FormStatus.failure && items.isEmpty;

  LettersListState copyWith({
    FormStatus? status,
    List<Letter>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) => LettersListState(
    status: status ?? this.status,
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    nextPage,
    hasMore,
    isLoadingMore,
    errorMessage,
  ];
}

/// Shared pagination + refresh behaviour for the inbox and sent lists.
abstract class LettersListCubit extends Cubit<LettersListState> {
  LettersListCubit(this._letterEvents, {this.pageSize = 20})
    : super(const LettersListState()) {
    _subscription = _letterEvents.changes.listen((_) => refresh(silent: true));
  }

  final LetterEvents _letterEvents;
  final int pageSize;
  StreamSubscription<void>? _subscription;
  bool _isFetching = false;

  Future<Result<List<Letter>>> fetchPage(int page);

  Future<void> load() async {
    if (state.status == FormStatus.idle) {
      await refresh();
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (_isFetching) return;
    _isFetching = true;

    if (!silent && state.items.isEmpty) {
      emit(state.copyWith(status: FormStatus.submitting, clearError: true));
    }

    final result = await fetchPage(0);
    if (isClosed) {
      _isFetching = false;
      return;
    }

    result.fold(
      onSuccess: (items) => emit(
        LettersListState(
          status: FormStatus.success,
          items: items,
          nextPage: 1,
          hasMore: items.length >= pageSize,
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          status: state.items.isEmpty ? FormStatus.failure : FormStatus.success,
          errorMessage: failure.message,
        ),
      ),
    );
    _isFetching = false;
  }

  Future<void> loadMore() async {
    if (_isFetching || !state.hasMore || state.isLoadingMore) return;
    _isFetching = true;
    emit(state.copyWith(isLoadingMore: true, clearError: true));

    final result = await fetchPage(state.nextPage);
    if (isClosed) {
      _isFetching = false;
      return;
    }

    result.fold(
      onSuccess: (nextItems) {
        final existingIds = state.items.map((letter) => letter.id).toSet();
        final merged = [
          ...state.items,
          ...nextItems.where((letter) => !existingIds.contains(letter.id)),
        ];
        emit(
          state.copyWith(
            status: FormStatus.success,
            items: merged,
            nextPage: state.nextPage + 1,
            hasMore: nextItems.length >= pageSize,
            isLoadingMore: false,
          ),
        );
      },
      onFailure: (failure) => emit(
        state.copyWith(isLoadingMore: false, errorMessage: failure.message),
      ),
    );
    _isFetching = false;
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
