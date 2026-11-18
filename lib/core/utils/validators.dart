/// Form validators shared by auth, profile and letter forms.
abstract final class Validators {
  static final _emailPattern = RegExp(
    r'^[a-zA-Z0-9.!#$%&’*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$',
  );
  static final _usernamePattern = RegExp(r'^[a-z][a-z0-9_]{2,19}$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Please enter your password.';
    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Please confirm your password.';
    if (value != original) return 'Passwords do not match.';
    return null;
  }

  static String? username(String? value) {
    final username = value?.trim().toLowerCase() ?? '';
    if (username.isEmpty) return 'Please choose a username.';
    if (username.length < 3) return 'Username must be at least 3 characters.';
    if (username.length > 20) return 'Username must be 20 characters or fewer.';
    if (!_usernamePattern.hasMatch(username)) {
      return 'Use lowercase letters, numbers or underscores, starting with a letter.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter your name.';
    if (name.length < 2) return 'Please enter at least 2 characters.';
    if (name.length > 60) return 'Name must be 60 characters or fewer.';
    return null;
  }

  static String? required(
    String? value, {
    String message = 'This field is required.',
  }) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? letterTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Give your letter a title.';
    if (title.length > 100) return 'Title must be 100 characters or fewer.';
    return null;
  }

  static String? letterContent(String? value) {
    final content = value?.trim() ?? '';
    if (content.isEmpty) return 'Your letter is still empty.';
    if (content.length > 10000) {
      return 'Letters can be at most 10,000 characters.';
    }
    return null;
  }
}
