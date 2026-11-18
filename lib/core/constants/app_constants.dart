abstract final class AppConstants {
  static const profilesTable = 'profiles';
  static const lettersTable = 'letters';
  static const letterAttachmentsTable = 'letter_attachments';
  static const notificationsTable = 'notifications';
  static const devicesTable = 'user_devices';
  static const avatarsBucket = 'avatars';
  static const letterAttachmentsBucket = 'letter-attachments';

  static const maxAvatarBytes = 5 * 1024 * 1024;
  static const avatarExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  static const maxLetterAttachmentBytes = 8 * 1024 * 1024;
  static const letterAttachmentExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  static const letterTitleMaxLength = 100;
  static const letterContentMaxLength = 10000;

  static const animationFast = Duration(milliseconds: 180);
  static const animationMedium = Duration(milliseconds: 320);
  static const animationSlow = Duration(milliseconds: 1200);

  static const pagePadding = 20.0;
  static const cardRadius = 24.0;
}
