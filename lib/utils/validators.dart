/// Form field validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const minPasswordLength = 6;

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Please enter your name';
    if (value.trim().length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// For choosing a new password (sign up).
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter a password';
    if (value.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters';
    }
    return null;
  }

  /// For entering an existing password (sign in).
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    return null;
  }
}
