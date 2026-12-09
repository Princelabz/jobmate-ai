import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Backend configuration, read from the `.env` file at the project root.
///
/// The file must define:
/// - `SUPABASE_URL` — e.g. `https://<project-ref>.supabase.co`
/// - `SUPABASE_PUBLISHABLE_KEY` — the Supabase **publishable** (anon)
///   key. Only this key ever reaches the app. NEVER put the
///   `service_role` key or the database password in `.env`, in code,
///   or anywhere the app can read it.
///
/// `.env` is gitignored (see `.gitignore`); copy `.env.example` to
/// create it. Until both values are present the app runs
/// unconfigured: every auth/database call fails with a clear
/// [AuthFailure]-style message telling the user the backend is not
/// connected. There is no local-accounts fallback — Phase 2 uses
/// real Supabase Auth only.
///
/// Load once in [main] via [load] before `Supabase.initialize`.
abstract final class BackendConfig {
  /// Loads `.env`. A missing or unreadable file is not a crash — the
  /// app simply reports itself as unconfigured.
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // No .env — isConfigured stays false.
    }
  }

  static String get supabaseUrl => dotenv.isInitialized
      ? dotenv.env['SUPABASE_URL']?.trim() ?? ''
      : '';

  static String get supabasePublishableKey => dotenv.isInitialized
      ? dotenv.env['SUPABASE_PUBLISHABLE_KEY']?.trim() ?? ''
      : '';

  static bool _initFailed = false;

  /// Called by [main] when `Supabase.initialize` throws, so the app
  /// does not later touch an uninitialised client.
  static void markInitFailed() => _initFailed = true;

  static bool get isConfigured =>
      !_initFailed &&
      supabaseUrl.isNotEmpty &&
      supabasePublishableKey.isNotEmpty;
}
