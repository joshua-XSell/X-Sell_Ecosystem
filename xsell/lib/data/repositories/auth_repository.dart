import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase/supabase_service.dart';

class AuthRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<Session?> signIn({
    required String email,
    required String password,
  }) async {
    if (!SupabaseService.isInitialized) {
      throw Exception(
        'Supabase is not configured. Add your keys in supabase_keys.dart',
      );
    }
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.session;
  }

  Future<void> signOut() async {
    if (!SupabaseService.isInitialized) return;
    await _client.auth.signOut();
  }
}
