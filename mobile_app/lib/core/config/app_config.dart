/// Build-time configuration. Pass with:
///   flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=...
/// The Supabase anon key is a public client key (protected by Row Level Security),
/// NOT a secret. Never put the OpenAI key or the service-role key in the app.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Android emulator reaches the host computer at 10.0.2.2 (not localhost).
  static const emulatorBaseUrl = 'http://10.0.2.2:8080';
  static const defaultBaseUrl = emulatorBaseUrl;
}
