class InputValidator {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String value) {
    final email = value.trim();

    if (email.isEmpty) {
      return 'Please enter your email.';
    }

    if (!_emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  static String? loginPassword(String value) {
    if (value.trim().isEmpty) {
      return 'Please enter your password.';
    }

    return null;
  }

  static String? signupPassword(String value) {
    if (value.trim().isEmpty) {
      return 'Please enter your password.';
    }

    if (value.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    return null;
  }
}
