import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';
import 'package:thoothu/features/notifications/domain/usecases/notification_usecases.dart';

class LetterNotificationState extends Equatable {
  const LetterNotificationState({
    this.status = FormStatus.idle,
    this.items = const [],
    this.nextPage = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.errorMessage,
    this.unreadCount = 0,
    this.preferences = const NotificationPreferences(),
    this.preferencesStatus = FormStatus.idle,
    this.isUpdatingPreferences = false,
  });

  final FormStatus status;
  final List<LetterNotification> items;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;
  final int unreadCount;
  final NotificationPreferences preferences;
  final FormStatus preferencesStatus;
  final bool isUpdatingPreferences;

  bool get isInitialLoading => status == FormStatus.submitting && items.isEmpty;

  bool get hasError => status == FormStatus.failure && items.isEmpty;

  bool get hasUnread => unreadCount > 0;

  LetterNotificationState copyWith({
    FormStatus? status,
    List<LetterNotification>? items,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    int? unreadCount,
    NotificationPreferences? preferences,
    FormStatus? preferencesStatus,
    bool? isUpdatingPreferences,
  }) => LetterNotificationState(
    status: status ?? this.status,
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    unreadCount: unreadCount ?? this.unreadCount,
    preferences: preferences ?? this.preferences,
    preferencesStatus: preferencesStatus ?? this.preferencesStatus,
    isUpdatingPreferences: isUpdatingPreferences ?? this.isUpdatingPreferences,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    nextPage,
    hasMore,
    isLoadingMore,
    errorMessage,
    unreadCount,
    preferences,
    preferencesStatus,
    isUpdatingPreferences,
  ];
}

@injectable
class LetterNotificationCubit extends Cubit<LetterNotificationState> {
  LetterNotificationCubit(
    this._getNotifications,
    this._getUnreadCount,
    this._markRead,
    this._markAllRead,
    this._getPreferences,
    this._updatePreferences,
  ) : pageSize = 30,
      super(const LetterNotificationState());

  final GetLetterNotifications _getNotifications;
  final GetNotificationUnreadCount _getUnreadCount;
  final MarkNotificationRead _markRead;
  final MarkAllNotificationsRead _markAllRead;
  final GetNotificationPreferences _getPreferences;
  final UpdateNotificationPreferences _updatePreferences;
  final int pageSize;

  bool _isFetching = false;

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

    final result = await _getNotifications(page: 0, pageSize: pageSize);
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
    if (!isClosed) await _refreshUnread();
  }

  Future<void> loadMore() async {
    if (_isFetching || !state.hasMore || state.isLoadingMore) return;
    _isFetching = true;
    emit(state.copyWith(isLoadingMore: true, clearError: true));

    final result = await _getNotifications(
      page: state.nextPage,
      pageSize: pageSize,
    );
    if (isClosed) {
      _isFetching = false;
      return;
    }

    result.fold(
      onSuccess: (nextItems) {
        final ids = state.items.map((item) => item.id).toSet();
        emit(
          state.copyWith(
            status: FormStatus.success,
            items: [
              ...state.items,
              ...nextItems.where((item) => !ids.contains(item.id)),
            ],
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

  Future<void> markRead(LetterNotification notification) async {
    if (notification.isRead) return;
    final result = await _markRead(notification.id);
    if (isClosed || !result.isSuccess) return;

    emit(
      state.copyWith(
        items: state.items
            .map(
              (item) => item.id == notification.id
                  ? item.copyWith(isRead: true)
                  : item,
            )
            .toList(),
        unreadCount: (state.unreadCount - 1).clamp(0, 9999),
      ),
    );
  }

  Future<void> markAllRead() async {
    if (state.unreadCount == 0) return;
    final result = await _markAllRead();
    if (isClosed || !result.isSuccess) {
      if (!isClosed && result.isFailure) {
        emit(state.copyWith(errorMessage: result.failureOrNull?.message));
      }
      return;
    }
    emit(
      state.copyWith(
        items: state.items
            .map((item) => item.isRead ? item : item.copyWith(isRead: true))
            .toList(),
        unreadCount: 0,
      ),
    );
  }

  Future<void> loadPreferences() async {
    if (state.preferencesStatus == FormStatus.submitting) return;
    emit(state.copyWith(preferencesStatus: FormStatus.submitting));
    final result = await _getPreferences();
    if (isClosed) return;
    result.fold(
      onSuccess: (preferences) => emit(
        state.copyWith(
          preferences: preferences,
          preferencesStatus: FormStatus.success,
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          preferencesStatus: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<bool> setPreference({
    bool? newLetter,
    bool? delivery,
    bool? letterRead,
    bool? partnerActivity,
  }) async {
    if (state.isUpdatingPreferences) return false;
    final updated = state.preferences.copyWith(
      newLetter: newLetter,
      delivery: delivery,
      letterRead: letterRead,
      partnerActivity: partnerActivity,
    );
    final previous = state.preferences;

    // Optimistic switch, rolled back if the server rejects it.
    emit(
      state.copyWith(
        preferences: updated,
        isUpdatingPreferences: true,
        clearError: true,
      ),
    );

    final result = await _updatePreferences(updated);
    if (isClosed) return false;

    if (result.isSuccess) {
      emit(
        state.copyWith(
          isUpdatingPreferences: false,
          preferencesStatus: FormStatus.success,
        ),
      );
      return true;
    }

    emit(
      state.copyWith(
        preferences: previous,
        isUpdatingPreferences: false,
        errorMessage: result.failureOrNull?.message,
      ),
    );
    return false;
  }

  Future<void> _refreshUnread() async {
    final result = await _getUnreadCount();
    if (isClosed) return;
    final count = result.dataOrNull;
    if (count != null && count != state.unreadCount) {
      emit(state.copyWith(unreadCount: count));
    }
  }

  void clearError() {
    if (state.errorMessage != null) emit(state.copyWith(clearError: true));
  }
}
