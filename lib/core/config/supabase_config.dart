/// Environment configuration for Supabase PostgreSQL backend sync.
///
/// Provide values at build/run time via `--dart-define`:
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://<project>.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=<anon-key>
/// ```
///
/// When omitted, Drafted gracefully operates in offline-only local JSON mode.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Default device scope identifier when running without Supabase Auth sign-in.
  static const String defaultUserId = 'local_device';

  /// Returns `true` only when both URL and anon key are provided.
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
