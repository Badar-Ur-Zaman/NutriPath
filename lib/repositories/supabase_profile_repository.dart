import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserProfile> fetchCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user is available.');
    }

    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) {
      throw StateError('Profile not found for the signed-in user.');
    }

    return UserProfile.fromSupabaseRow(Map<String, dynamic>.from(row));
  }
}
