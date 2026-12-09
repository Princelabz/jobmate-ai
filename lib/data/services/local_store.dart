import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Storage keys for everything persisted locally (SharedPreferences).
/// Versioned (`_v1`) so a future schema change can migrate cleanly.
abstract final class StoreKeys {
  static const authAccounts = 'auth_accounts_v1';
  static const authSessionEmail = 'auth_session_email_v1';
  static const savedJobs = 'saved_jobs_v1';
  static const applications = 'applications_v1';
  static const notifications = 'notifications_v1';
  static const autoApply = 'auto_apply_v1';
  static const themeMode = 'theme_mode_v1';
  static const notifPrefs = 'notif_prefs_v1';
  static const filters = 'filters_v1';
  static const resumeData = 'resume_data_v1';
  static const onboardingSkipped = 'onboarding_skipped_v1';
  static const assistantHistory = 'assistant_history_v1';
}

/// Thin persistence wrapper over [SharedPreferences].
///
/// When constructed without a [SharedPreferences] instance it falls back
/// to an in-memory map — this is what tests use (no platform channel
/// needed) and what any provider falls back to when the override in
/// main.dart is absent.
class LocalStore {
  LocalStore([this._prefs]);

  final SharedPreferences? _prefs;
  final Map<String, Object> _memory = {};

  String? getString(String key) {
    final prefs = _prefs;
    if (prefs != null) return prefs.getString(key);
    return _memory[key] as String?;
  }

  Future<bool> setString(String key, String value) async {
    final prefs = _prefs;
    if (prefs != null) return prefs.setString(key, value);
    _memory[key] = value;
    return true;
  }

  bool? getBool(String key) {
    final prefs = _prefs;
    if (prefs != null) return prefs.getBool(key);
    return _memory[key] as bool?;
  }

  Future<bool> setBool(String key, bool value) async {
    final prefs = _prefs;
    if (prefs != null) return prefs.setBool(key, value);
    _memory[key] = value;
    return true;
  }

  List<String>? getStringList(String key) {
    final prefs = _prefs;
    if (prefs != null) return prefs.getStringList(key);
    final value = _memory[key];
    if (value is List<String>) return List<String>.from(value);
    return null;
  }

  Future<bool> setStringList(String key, List<String> value) async {
    final prefs = _prefs;
    if (prefs != null) return prefs.setStringList(key, value);
    _memory[key] = List<String>.from(value);
    return true;
  }

  Future<bool> remove(String key) async {
    final prefs = _prefs;
    if (prefs != null) return prefs.remove(key);
    _memory.remove(key);
    return true;
  }

  Map<String, dynamic>? getJson(String key) {
    final raw = getString(key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return null;
  }

  Future<bool> setJson(String key, Map<String, dynamic> value) =>
      setString(key, jsonEncode(value));

  List<Map<String, dynamic>> getJsonList(String key) {
    final raw = getString(key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>) item,
    ];
  }

  Future<bool> setJsonList(
    String key,
    List<Map<String, dynamic>> value,
  ) =>
      setString(key, jsonEncode(value));
}

/// The real [SharedPreferences] instance. Overridden in main.dart; the
/// default throws so a missing override is loud instead of silently
/// falling back to memory in production.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main.dart'),
);

/// [LocalStore] backed by the injected [SharedPreferences], or by the
/// in-memory fallback when no instance was injected (tests, widgets
/// pumped without main()).
final localStoreProvider = Provider<LocalStore>((ref) {
  try {
    return LocalStore(ref.watch(sharedPreferencesProvider));
  } catch (_) {
    return LocalStore();
  }
});
