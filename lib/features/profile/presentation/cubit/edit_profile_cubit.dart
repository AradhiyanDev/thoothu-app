import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class EditProfileState extends Equatable {
  const EditProfileState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.isCheckingUsername = false,
    this.usernameAvailable,
    this.usernameMessage,
    this.updatedProfile,
  });

  final FormStatus status;
  final String? errorMessage;
  final bool isCheckingUsername;
  final bool? usernameAvailable;
  final String? usernameMessage;
  final UserProfile? updatedProfile;

  bool get isSubmitting => status == FormStatus.submitting;

  EditProfileState copyWith({
    FormStatus? status,
    String? errorMessage,
    bool? isCheckingUsername,
    bool? usernameAvailable,
    String? usernameMessage,
    UserProfile? updatedProfile,
    bool clearUsernameResult = false,
    bool clearError = false,
  }) => EditProfileState(
    status: status ?? this.status,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    isCheckingUsername: isCheckingUsername ?? this.isCheckingUsername,
    usernameAvailable: clearUsernameResult
        ? null
        : usernameAvailable ?? this.usernameAvailable,
    usernameMessage: clearUsernameResult
        ? null
        : usernameMessage ?? this.usernameMessage,
    updatedProfile: updatedProfile ?? this.updatedProfile,
  );

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    isCheckingUsername,
    usernameAvailable,
    usernameMessage,
    updatedProfile,
  ];
}

@injectable
class EditProfileCubit extends Cubit<EditProfileState> {
  EditProfileCubit(
    this._isUsernameAvailable,
    this._uploadAvatar,
    this._updateProfile,
  ) : super(const EditProfileState());

  final IsUsernameAvailable _isUsernameAvailable;
  final UploadAvatar _uploadAvatar;
  final UpdateProfile _updateProfile;
  UserProfile? _originalProfile;

  int _usernameRequest = 0;

  void setProfile(UserProfile profile) {
    _originalProfile = profile;
    emit(const EditProfileState());
  }

  Future<void> checkUsername(String username) async {
    final original = _originalProfile;
    if (original == null) return;
    final normalized = username.trim().toLowerCase();
    if (normalized == original.username) {
      emit(
        state.copyWith(isCheckingUsername: false, clearUsernameResult: true),
      );
      return;
    }

    final error = Validators.username(username);
    if (error != null) {
      emit(
        state.copyWith(isCheckingUsername: false, clearUsernameResult: true),
      );
      return;
    }

    final request = ++_usernameRequest;
    emit(state.copyWith(isCheckingUsername: true, clearUsernameResult: true));

    final result = await _isUsernameAvailable(normalized);
    if (isClosed || request != _usernameRequest) return;

    result.fold(
      onSuccess: (available) => emit(
        state.copyWith(
          isCheckingUsername: false,
          usernameAvailable: available,
          usernameMessage: available
              ? 'That username is available'
              : 'That username is already taken',
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          isCheckingUsername: false,
          usernameAvailable: null,
          usernameMessage: failure.message,
        ),
      ),
    );
  }

  Future<bool> submit({
    required String userId,
    required String username,
    required String fullName,
    Uint8List? avatarBytes,
    String? avatarExtension,
  }) async {
    if (state.isSubmitting) return false;

    final usernameError = Validators.username(username);
    final nameError = Validators.fullName(fullName);
    if (usernameError != null || nameError != null) {
      emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: usernameError ?? nameError,
        ),
      );
      return false;
    }

    final normalized = username.trim().toLowerCase();
    if (normalized != _originalProfile?.username) {
      final availability = await _isUsernameAvailable(normalized);
      if (isClosed) return false;
      if (availability.isFailure || availability.dataOrNull == false) {
        emit(
          state.copyWith(
            status: FormStatus.failure,
            errorMessage:
                availability.failureOrNull?.message ??
                'That username is already taken.',
            usernameAvailable: false,
            usernameMessage: 'That username is already taken',
          ),
        );
        return false;
      }
    }

    emit(state.copyWith(status: FormStatus.submitting, clearError: true));

    String? avatarUrl;
    if (avatarBytes != null && avatarExtension != null) {
      final upload = await _uploadAvatar(
        userId: userId,
        bytes: avatarBytes,
        fileExtension: avatarExtension,
      );
      if (isClosed) return false;
      final failure = upload.failureOrNull;
      if (failure != null) {
        emit(
          state.copyWith(
            status: FormStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      }
      avatarUrl = upload.dataOrNull;
    }

    final result = await _updateProfile(
      username: normalized,
      fullName: fullName.trim(),
      avatarUrl: avatarUrl,
    );
    if (isClosed) return false;

    var updated = false;
    result.fold(
      onSuccess: (profile) {
        updated = true;
        _originalProfile = profile;
        emit(
          state.copyWith(status: FormStatus.success, updatedProfile: profile),
        );
      },
      onFailure: (failure) => emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
    return updated;
  }
}
