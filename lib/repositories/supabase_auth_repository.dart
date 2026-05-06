import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/auth_failure.dart';
import '../models/signup_profile.dart';
import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  bool get isAuthenticated => currentSession != null;

  @override
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  @override
  Future<bool> emailRegistered(String email) async {
    try {
      final response = await _client.rpc(
        'email_registered',
        params: {'input_email': _normalizeEmail(email)},
      );

      return response == true;
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
    } catch (error) {
      throw _mapUnknownError(error);
    }
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = _normalizeEmail(email);
      final exists = await emailRegistered(normalizedEmail);

      if (!exists) {
        return AuthResult.failure(AuthFailure.userNotFound());
      }

      await _client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      return const AuthResult.success();
    } on AuthFailure catch (failure) {
      return AuthResult.failure(failure);
    } on AuthException catch (error) {
      return AuthResult.failure(_mapAuthException(error));
    } catch (error) {
      return AuthResult.failure(_mapUnknownError(error));
    }
  }

  @override
  Future<AuthResult> signUp({
    required SignupProfile profile,
    required String password,
  }) async {
    try {
      final normalizedEmail = _normalizeEmail(profile.email);
      final exists = await emailRegistered(normalizedEmail);

      if (exists) {
        return AuthResult.failure(AuthFailure.emailAlreadyExists());
      }

      final normalizedProfile = SignupProfile(
        email: normalizedEmail,
        onboardingData: profile.onboardingData,
        goal: profile.goal,
      );

      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: normalizedProfile.toMetadata(),
      );

      if (response.session != null) {
        await _client.auth.signOut();
      }

      return const AuthResult.success();
    } on AuthFailure catch (failure) {
      return AuthResult.failure(failure);
    } on AuthException catch (error) {
      return AuthResult.failure(_mapAuthException(error));
    } catch (error) {
      return AuthResult.failure(_mapUnknownError(error));
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  AuthFailure _mapAuthException(AuthException error) {
    final message = error.message.toLowerCase();
    final code = error.code?.toLowerCase();

    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        message.contains('already registered') ||
        message.contains('already exists')) {
      return AuthFailure.emailAlreadyExists();
    }

    if (code == 'invalid_credentials' ||
        code == 'invalid_grant' ||
        message.contains('invalid login credentials') ||
        message.contains('invalid credentials')) {
      return AuthFailure.invalidPassword();
    }

    if (code == 'email_not_confirmed' ||
        code == 'email_not_confirmed_error' ||
        message.contains('email not confirmed') ||
        message.contains('email_not_confirmed') ||
        message.contains('confirm your email')) {
      return AuthFailure.emailNotConfirmed();
    }

    if (code == 'signup_disabled' || message.contains('signups not allowed')) {
      return AuthFailure.backendConfiguration(
        'Supabase email signups are disabled. Enable email signups in Authentication settings.',
        error,
      );
    }

    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        message.contains('rate limit')) {
      return AuthFailure.validation(
        'Too many attempts. Please wait a moment and try again.',
      );
    }

    if (error is AuthRetryableFetchException) {
      return AuthFailure.network(error);
    }

    if (error is AuthWeakPasswordException) {
      return AuthFailure.validation('Password must be at least 6 characters.');
    }

    return AuthFailure.unknown(error);
  }

  AuthFailure _mapPostgrestException(PostgrestException error) {
    final message = error.message.toLowerCase();
    final code = error.code?.toLowerCase();

    if (code == 'pgrst202' ||
        message.contains('email_registered') ||
        message.contains('could not find the function') ||
        message.contains('schema cache')) {
      return AuthFailure.backendConfiguration(
        'Supabase setup is incomplete. Please run the profiles auth migration, then try again.',
        error,
      );
    }

    if (message.contains('failed host lookup') ||
        message.contains('connection') ||
        message.contains('network')) {
      return AuthFailure.network(error);
    }

    return AuthFailure.unknown(error);
  }

  AuthFailure _mapUnknownError(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('email_registered') ||
        message.contains('could not find the function') ||
        message.contains('schema cache')) {
      return AuthFailure.backendConfiguration(
        'Supabase setup is incomplete. Please run the profiles auth migration, then try again.',
        error,
      );
    }

    if (message.contains('socket') ||
        message.contains('failed host lookup') ||
        message.contains('connection') ||
        message.contains('network') ||
        message.contains('timeout')) {
      return AuthFailure.network(error);
    }

    return AuthFailure.unknown(error);
  }
}
