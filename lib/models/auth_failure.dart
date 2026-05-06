enum AuthFailureCode {
  userNotFound,
  emailAlreadyExists,
  invalidPassword,
  emailNotConfirmed,
  networkError,
  backendConfiguration,
  validationError,
  unknown,
}

extension AuthFailureCodeName on AuthFailureCode {
  String get wireName {
    switch (this) {
      case AuthFailureCode.userNotFound:
        return 'USER_NOT_FOUND';
      case AuthFailureCode.emailAlreadyExists:
        return 'EMAIL_ALREADY_EXISTS';
      case AuthFailureCode.invalidPassword:
        return 'INVALID_PASSWORD';
      case AuthFailureCode.emailNotConfirmed:
        return 'EMAIL_NOT_CONFIRMED';
      case AuthFailureCode.networkError:
        return 'NETWORK_ERROR';
      case AuthFailureCode.backendConfiguration:
        return 'BACKEND_CONFIGURATION_ERROR';
      case AuthFailureCode.validationError:
        return 'VALIDATION_ERROR';
      case AuthFailureCode.unknown:
        return 'UNKNOWN_ERROR';
    }
  }
}

class AuthFailure implements Exception {
  const AuthFailure({required this.code, required this.message, this.cause});

  factory AuthFailure.userNotFound() {
    return const AuthFailure(
      code: AuthFailureCode.userNotFound,
      message: 'Account not found. Please get started first.',
    );
  }

  factory AuthFailure.emailAlreadyExists() {
    return const AuthFailure(
      code: AuthFailureCode.emailAlreadyExists,
      message: 'This email already exists. Please sign in instead.',
    );
  }

  factory AuthFailure.invalidPassword() {
    return const AuthFailure(
      code: AuthFailureCode.invalidPassword,
      message: 'Invalid credentials',
    );
  }

  factory AuthFailure.emailNotConfirmed() {
    return const AuthFailure(
      code: AuthFailureCode.emailNotConfirmed,
      message:
          'Please confirm your email before signing in. Check your inbox for the Supabase confirmation link.',
    );
  }

  factory AuthFailure.network([Object? cause]) {
    return AuthFailure(
      code: AuthFailureCode.networkError,
      message: 'Network error. Please check your connection and try again.',
      cause: cause,
    );
  }

  factory AuthFailure.backendConfiguration(String message, [Object? cause]) {
    return AuthFailure(
      code: AuthFailureCode.backendConfiguration,
      message: message,
      cause: cause,
    );
  }

  factory AuthFailure.validation(String message) {
    return AuthFailure(code: AuthFailureCode.validationError, message: message);
  }

  factory AuthFailure.unknown([Object? cause]) {
    return AuthFailure(
      code: AuthFailureCode.unknown,
      message: 'Something went wrong. Please try again.',
      cause: cause,
    );
  }

  final AuthFailureCode code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthFailure(${code.wireName}): $message';
}

class AuthResult {
  const AuthResult._(this.failure);

  const AuthResult.success() : this._(null);

  const AuthResult.failure(AuthFailure failure) : this._(failure);

  final AuthFailure? failure;

  bool get isSuccess => failure == null;
}
