import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';

class AvatarSelection {
  const AvatarSelection({required this.bytes, required this.extension});

  final Uint8List bytes;
  final String extension;
}

abstract final class AvatarPicker {
  static final ImagePicker _picker = ImagePicker();

  static Future<AvatarSelection?> pick() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 88,
    );
    if (image == null) return null;

    final bytes = await image.readAsBytes();
    if (bytes.lengthInBytes > AppConstants.maxAvatarBytes) {
      throw const ValidationFailure(
        'That image is too large. Please choose one under 5 MB.',
      );
    }

    final extension = image.name.split('.').last.toLowerCase();
    if (!AppConstants.avatarExtensions.contains(extension)) {
      throw const ValidationFailure('Please choose a JPG, PNG or WebP image.');
    }

    return AvatarSelection(bytes: bytes, extension: extension);
  }
}
