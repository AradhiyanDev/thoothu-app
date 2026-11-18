import 'package:image_picker/image_picker.dart';
import 'package:thoothu/core/constants/app_constants.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';

abstract final class LetterAttachmentPicker {
  static final ImagePicker _picker = ImagePicker();

  static Future<List<PendingLetterAttachment>> pick({int maxCount = 4}) async {
    final images = await _picker.pickMultiImage(
      maxWidth: 1800,
      maxHeight: 1800,
      imageQuality: 88,
      limit: maxCount,
    );
    if (images.isEmpty) return const [];

    final attachments = <PendingLetterAttachment>[];
    for (final image in images.take(maxCount)) {
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) continue;
      if (bytes.lengthInBytes > AppConstants.maxLetterAttachmentBytes) {
        throw const ValidationFailure(
          'One of those images is too large. Please choose images under 8 MB.',
        );
      }

      final extension = image.name.contains('.')
          ? image.name.split('.').last.toLowerCase()
          : '';
      if (!AppConstants.letterAttachmentExtensions.contains(extension)) {
        throw const ValidationFailure('Please choose JPG, PNG or WebP images.');
      }

      attachments.add(
        PendingLetterAttachment(
          fileName: image.name,
          contentType: switch (extension) {
            'png' => 'image/png',
            'webp' => 'image/webp',
            _ => 'image/jpeg',
          },
          bytes: bytes,
        ),
      );
    }
    return attachments;
  }
}
