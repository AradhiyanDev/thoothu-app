import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class PublicProfileState extends Equatable {
  const PublicProfileState({
    this.status = FormStatus.idle,
    this.profile,
    this.errorMessage,
  });

  final FormStatus status;
  final UserProfile? profile;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, profile, errorMessage];
}

@injectable
class PublicProfileCubit extends Cubit<PublicProfileState> {
  PublicProfileCubit(this._getProfileById) : super(const PublicProfileState());

  final GetProfileById _getProfileById;
  String? _loadedId;

  Future<void> load(String id) async {
    if (_loadedId == id && state.status == FormStatus.success) return;
    _loadedId = id;
    emit(const PublicProfileState(status: FormStatus.submitting));

    final result = await _getProfileById(id);
    if (isClosed) return;
    result.fold(
      onSuccess: (profile) => emit(
        PublicProfileState(status: FormStatus.success, profile: profile),
      ),
      onFailure: (failure) => emit(
        PublicProfileState(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
