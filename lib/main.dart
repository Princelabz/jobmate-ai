import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/backend_config.dart';
import 'data/services/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Phase 2: Supabase config comes from .env (SUPABASE_URL +
  // SUPABASE_PUBLISHABLE_KEY). Without it the app starts unconfigured
  // and every auth/database call explains that the backend is not
  // connected — there is no local-accounts fallback.
  await BackendConfig.load();
  if (BackendConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: BackendConfig.supabaseUrl,
        publishableKey: BackendConfig.supabasePublishableKey,
      );
    } catch (e) {
      BackendConfig.markInitFailed();
      debugPrint('Supabase init failed — running unconfigured: $e');
    }
  }
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );
}
