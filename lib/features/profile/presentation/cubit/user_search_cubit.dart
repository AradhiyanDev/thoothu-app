import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/utils/debouncer.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class UserSearchState extends Equatable {
  const UserSearchState({
    this.query = '',
    this.isLoading = false,
    this.results = const [],
    this.errorMessage,
    this.hasSearched = false,
  });

  final String query;
  final bool isLoading;
  final List<UserProfile> results;
  final String? errorMessage;
  final bool hasSearched;

  @override
  List<Object?> get props => [
    query,
    isLoading,
    results,
    errorMessage,
    hasSearched,
  ];
}

@injectable
class UserSearchCubit extends Cubit<UserSearchState> {
  UserSearchCubit(this._searchUsers) : super(const UserSearchState());

  final SearchUsers _searchUsers;
  final Debouncer _debouncer = Debouncer();
  int _request = 0;

  void search(String query) {
    final trimmed = query.trim();
    emit(
      UserSearchState(
        query: query,
        isLoading: trimmed.length >= 2,
        results: trimmed.length < 2 ? const [] : state.results,
        hasSearched: state.hasSearched,
      ),
    );

    _debouncer.run(() => _performSearch(trimmed));
  }

  Future<void> _performSearch(String query) async {
    if (query.length < 2) {
      emit(UserSearchState(query: query, hasSearched: false));
      return;
    }

    final request = ++_request;
    final result = await _searchUsers(query);
    if (isClosed || request != _request) return;

    result.fold(
      onSuccess: (users) => emit(
        UserSearchState(query: query, results: users, hasSearched: true),
      ),
      onFailure: (failure) => emit(
        UserSearchState(
          query: query,
          hasSearched: true,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  void clear() {
    _debouncer.cancel();
    _request++;
    emit(const UserSearchState());
  }

  @override
  Future<void> close() {
    _debouncer.cancel();
    return super.close();
  }
}
