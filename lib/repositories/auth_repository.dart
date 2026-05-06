import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/auth_failure.dart';
import '../models/signup_profile.dart';

abstract class AuthRepository {
  Future<AuthResult> signIn({required String email, required String password});

  Future<AuthResult> signUp({
    required SignupProfile profile,
    required String password,
  });

  Future<bool> emailRegistered(String email);

  Future<void> signOut();

  Session? get currentSession;

  bool get isAuthenticated;

  Stream<AuthState> get authStateChanges;
}
