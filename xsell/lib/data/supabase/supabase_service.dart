import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static bool _initialized = false;
  static bool get isInitialized => _initialized;
  static SupabaseClient? get client =>
      _initialized ? Supabase.instance.client : null;

  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    if (url.isEmpty || anonKey.isEmpty || url == 'YOUR_SUPABASE_URL') {
      _initialized = false;
      return;
    }
    if (_initialized) return;
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: true),
    );
    _initialized = true;
  }
}
