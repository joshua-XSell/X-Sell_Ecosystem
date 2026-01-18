/// Supabase configuration
/// TODO: Replace with your project URL and anon key.
class SupabaseKeys {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://otxcqvnohlvskakydarz.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im90eGNxdm5vaGx2c2tha3lkYXJ6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTMzNTYzNjUsImV4cCI6MjA2ODkzMjM2NX0.4HArr2bjpbEKtvPUvo650KAYQVMluPh7z1WjNGLbR0o',
  );

  static bool get isConfigured =>
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      url != 'YOUR_SUPABASE_URL' &&
      anonKey != 'YOUR_SUPABASE_ANON_KEY';
}
