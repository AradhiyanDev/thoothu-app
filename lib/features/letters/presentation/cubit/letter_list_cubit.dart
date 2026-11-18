import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/error/result.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart';

enum LetterListMode { received, sent, drafts, archived }

extension LetterListModeX on LetterListMode {
  String get label => switch (this) {
    LetterListMode.received => 'Received',
    LetterListMode.sent => 'Sent',
    LetterListMode.drafts => 'Drafts',
    LetterListMode.archived => 'Archive',
  };

  bool get isEmptyMessage => this == LetterListMode.archived;
}

class LetterListState extends Equatable {
  const LetterListState({
    this.mode = LetterListMode.received,
    this.status = FormStatus.idle,
    this.items = const [],
    this.nextPage = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.errorMessage,
    this.query = '',
    this.unreadCount = 0,
    this.isArchiving = false,
  });

  final LetterListMode mode;
  final FormStatus status;
  final List<Letter> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;
  final String query;
  final int unreadCount;
  final bool isArchiving;

  bool get isInitialLoading => status == FormStatus.submitting && items.isEmpty;

  bool get hasError => status == FormStatus.failure && items.isEmpty;

  bool get isSearching => query.trim().isNotEmpty;

  List<Letter> get visibleItems {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return items;
    return items.where((letter) {
      return letter.title.toLowerCase().contains(needle) ||
          letter.content.toLowerCase().contains(needle) ||
          (letter.sender?.displayName.toLowerCase().contains(needle) ??
              false) ||
          (letter.recipient?.displayName.toLowerCase().contains(needle) ??
              false);
    }).toList();
  }

  LetterListState copyWith({
    LetterListMode? mode,
    FormStatus? status,
    List<Letter>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    String? query,
    int? unreadCount,
    bool? isArchiving,
  }) => LetterListState(
    mode: mode ?? this.mode,
    status: status ?? this.status,
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    query: query ?? this.query,
    unreadCount: unreadCount ?? this.unreadCount,
    isArchiving: isArchiving ?? this.isArchiving,
  );

  @override
  List<Object?> get props => [
    mode,
    status,
    items,
    nextPage,
    hasMore,
    isLoadingMore,
    errorMessage,
    query,
    unreadCount,
    isArchiving,
  ];
}

/// One cubit for every letter list surface: received, sent, drafts and archive.
@injectable
class LetterListCubit extends Cubit<LetterListState> {
  LetterListCubit(
    this._getInbox,
    this._getSentLetters,
    this._getDrafts,
    this._getArchivedLetters,
    this._getUnreadCount,
    this._archiveLetter,
    this._deleteDraft,
    LetterEvents letterEvents,
  ) : pageSize = 20,
      super(const LetterListState()) {
    _subscription = letterEvents.changes.listen((_) => refresh(silent: true));
  }

  final GetInbox _getInbox;
  final GetSentLetters _getSentLetters;
  final GetDrafts _getDrafts;
  final GetArchivedLetters _getArchivedLetters;
  final GetUnreadCount _getUnreadCount;
  final ArchiveLetter _archiveLetter;
  final DeleteLetterDraft _deleteDraft;
  final int pageSize;

  StreamSubscription<void>? _subscription;
  bool _isFetching = false;

  Future<void> load({LetterListMode? mode}) async {
    if (mode != null && mode != state.mode) {
      emit(
        state.copyWith(
          mode: mode,
          items: const [],
          status: FormStatus.idle,
          nextPage: 0,
          hasMore: true,
          clearError: true,
          query: '',
        ),
      );
    }
    if (state.status == FormStatus.idle) {
      await refresh();
    }
  }

  Future<void> setMode(LetterListMode mode) async {
    if (mode == state.mode) return;
    emit(
      state.copyWith(
        mode: mode,
        items: const [],
        status: FormStatus.idle,
        nextPage: 0,
        hasMore: true,
        clearError: true,
        query: '',
      ),
    );
    await refresh();
  }

  Future<void> refresh({bool silent = false}) async {
    if (_isFetching) return;
    _isFetching = true;

    if (!silent && state.items.isEmpty) {
      emit(state.copyWith(status: FormStatus.submitting, clearError: true));
    }

    final result = await _fetchPage(0);
    if (isClosed) {
      _isFetching = false;
      return;
    }

    result.fold(
      onSuccess: (items) => emit(
        state.copyWith(
          status: FormStatus.success,
          items: items,
          nextPage: 1,
          hasMore: items.length >= pageSize,
          clearError: true,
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

    if (!isClosed) unawaited(_refreshUnreadCount());
  }

  Future<void> loadMore() async {
    if (_isFetching || !state.hasMore || state.isLoadingMore) return;
    _isFetching = true;
    emit(state.copyWith(isLoadingMore: true, clearError: true));

    final result = await _fetchPage(state.nextPage);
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

  void search(String query) {
    emit(state.copyWith(query: query, clearError: true));
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  /// Replaces a letter in-place after reading, sending or refreshing detail.
  void upsert(Letter letter) {
    final index = state.items.indexWhere((item) => item.id == letter.id);
    if (index == -1) return;
    final items = [...state.items];
    items[index] = letter;
    emit(state.copyWith(items: items));
  }

  void remove(String letterId) {
    final items = state.items.where((item) => item.id != letterId).toList();
    if (items.length == state.items.length) return;
    emit(state.copyWith(items: items));
  }

  Future<bool> archive(Letter letter, {required bool archived}) async {
    if (state.isArchiving) return false;
    emit(state.copyWith(isArchiving: true, clearError: true));
    final result = await _archiveLetter(letter.id, archived: archived);
    if (isClosed) return false;
    emit(state.copyWith(isArchiving: false));

    return result.fold(
      onSuccess: (updated) {
        if (archived) {
          remove(updated.id);
        } else {
          upsert(updated);
        }
        unawaited(_refreshUnreadCount());
        return true;
      },
      onFailure: (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
    );
  }

  Future<bool> deleteDraft(String draftId) async {
    if (state.isArchiving) return false;
    emit(state.copyWith(isArchiving: true, clearError: true));
    final result = await _deleteDraft(draftId);
    if (isClosed) return false;
    emit(state.copyWith(isArchiving: false));

    return result.fold(
      onSuccess: (_) {
        remove(draftId);
        return true;
      },
      onFailure: (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
    );
  }

  Future<Result<List<Letter>>> _fetchPage(int page) {
    return switch (state.mode) {
      LetterListMode.received => _getInbox(page: page, pageSize: pageSize),
      LetterListMode.sent => _getSentLetters(page: page, pageSize: pageSize),
      LetterListMode.drafts => _getDrafts(page: page, pageSize: pageSize),
      LetterListMode.archived => _getArchivedLetters(
        page: page,
        pageSize: pageSize,
      ),
    };
  }

  Future<void> _refreshUnreadCount() async {
    final result = await _getUnreadCount();
    if (isClosed) return;
    final count = result.dataOrNull;
    if (count != null && count != state.unreadCount) {
      emit(state.copyWith(unreadCount: count));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
