import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class ProfileSetupState extends Equatable {
  const ProfileSetupState({
    this.status = FormStatus.idle,
    this.errorMessage,
    this.isCheckingUsername = false,
    this.usernameAvailable,
    this.usernameMessage,
  });

  final FormStatus status;
  final String? errorMessage;
  final bool isCheckingUsername;
  final bool? usernameAvailable;
  final String? usernameMessage;

  bool get isSubmitting => status == FormStatus.submitting;

  ProfileSetupState copyWith({
    FormStatus? status,
    String? errorMessage,
    bool? isCheckingUsername,
    bool? usernameAvailable,
    String? usernameMessage,
    bool clearUsernameResult = false,
    bool clearError = false,
  }) => ProfileSetupState(
    status: status ?? this.status,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    isCheckingUsername: isCheckingUsername ?? this.isCheckingUsername,
    usernameAvailable: clearUsernameResult
        ? null
        : usernameAvailable ?? this.usernameAvailable,
    usernameMessage: clearUsernameResult
        ? null
        : usernameMessage ?? this.usernameMessage,
  );

  @override
  List<Object?> get props => [
    status,
    errorMessage,
    isCheckingUsername,
    usernameAvailable,
    usernameMessage,
  ];
}

@injectable
class ProfileSetupCubit extends Cubit<ProfileSetupState> {
  ProfileSetupCubit(
    this._isUsernameAvailable,
    this._uploadAvatar,
    this._createProfile,
  ) : super(const ProfileSetupState());

  final IsUsernameAvailable _isUsernameAvailable;
  final UploadAvatar _uploadAvatar;
  final CreateProfile _createProfile;

  int _usernameRequest = 0;

  Future<void> checkUsername(String username) async {
    final error = Validators.username(username);
    if (error != null) {
      emit(
        state.copyWith(isCheckingUsername: false, clearUsernameResult: true),
      );
      return;
    }

    final request = ++_usernameRequest;
    emit(state.copyWith(isCheckingUsername: true, clearUsernameResult: true));

    final result = await _isUsernameAvailable(username.trim());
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
    String? bio,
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

    emit(
      state.copyWith(
        status: FormStatus.submitting,
        clearError: true,
        isCheckingUsername: false,
      ),
    );

    final normalized = username.trim().toLowerCase();
    final availability = await _isUsernameAvailable(normalized);
    if (isClosed) return false;
    final available = availability.dataOrNull;
    if (availability.isFailure || available == false) {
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

    final result = await _createProfile(
      username: normalized,
      fullName: fullName.trim(),
      avatarUrl: avatarUrl,
      bio: bio,
    );
    if (isClosed) return false;

    var created = false;
    result.fold(
      onSuccess: (_) {
        created = true;
        emit(state.copyWith(status: FormStatus.success));
      },
      onFailure: (failure) => emit(
        state.copyWith(
          status: FormStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
    return created;
  }
}
