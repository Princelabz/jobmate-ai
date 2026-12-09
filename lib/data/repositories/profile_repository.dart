import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/backend_config.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Reads/writes the signed-in user's profile across the Phase 2
/// tables: `profiles` (the row itself), `skills` (one row per skill)
/// and `job_preferences` (roles, locations, salary, work mode,
/// employment type).
///
/// The `profiles` row keeps its `skills` / `preferred_*` columns as
/// well — they mirror [UserProfile] and stay in sync with the two
/// detail tables, so older reads keep working. The detail tables are
/// the source of truth for skills and preferences when their rows
/// exist; the `profiles` columns are the fallback.
class ProfileRepository {
  ProfileRepository([SupabaseClient? client]) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient get _client {
    final injected = _injectedClient;
    if (injected != null) return injected;
    if (!BackendConfig.isConfigured) {
      throw const AuthFailure(
        'Supabase is not connected. Add your Supabase URL and '
        'publishable key to .env and restart the app.',
      );
    }
    return Supabase.instance.client;
  }

  /// Fetches the full profile for [userId], merging the `profiles`
  /// row with the `skills` and `job_preferences` tables. Returns a
  /// blank profile (email only) when no row exists yet.
  Future<UserProfile> fetchProfile({
    required String userId,
    required String email,
    String name = '',
  }) async {
    final client = _client;
    Map<String, dynamic>? row;
    try {
      row = await client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
    } on PostgrestException {
      rethrow;
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
    if (row == null) {
      return UserProfile(name: name, email: email);
    }
    var profile = rowToProfile(row, fallbackEmail: email);

    // Detail tables win over the denormalised columns when present.
    try {
      final skillRows = await client
          .from('skills')
          .select('name')
          .eq('user_id', userId);
      if (skillRows.isNotEmpty) {
        profile = profile.copyWith(
          skills: [
            for (final r in skillRows)
              (r['name'] as Object?)?.toString() ?? '',
          ].where((s) => s.isNotEmpty).toList(),
        );
      }
      final prefs = await client
          .from('job_preferences')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (prefs != null) {
        profile = profile.copyWith(
          preferredRoles: _stringList(prefs['preferred_roles']),
          preferredLocations: _stringList(prefs['preferred_locations']),
          salaryExpectationLpa:
              (prefs['salary_expectation_lpa'] as num?)?.toDouble() ??
                  profile.salaryExpectationLpa,
          workMode: (prefs['work_mode'] as String?) ?? profile.workMode,
          employmentType:
              (prefs['employment_type'] as String?) ?? profile.employmentType,
        );
      }
    } on PostgrestException {
      // Detail tables missing (migrations not run yet) — the profiles
      // row alone is still a usable profile.
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
    return profile;
  }

  /// Persists [profile] for [userId]: upserts the `profiles` row,
  /// replaces the user's `skills` rows, and upserts `job_preferences`.
  Future<void> saveProfile({
    required String userId,
    required UserProfile profile,
  }) async {
    final client = _client;
    try {
      await client.from('profiles').upsert(profileToRow(userId, profile));
      await client.from('skills').delete().eq('user_id', userId);
      if (profile.skills.isNotEmpty) {
        await client.from('skills').insert([
          for (final skill in profile.skills)
            {'user_id': userId, 'name': skill},
        ]);
      }
      await client.from('job_preferences').upsert({
        'user_id': userId,
        'preferred_roles': profile.preferredRoles,
        'preferred_locations': profile.preferredLocations,
        'salary_expectation_lpa': profile.salaryExpectationLpa,
        'work_mode': profile.workMode,
        'employment_type': profile.employmentType,
      });
    } on PostgrestException catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
  }

  /// Creates the `profiles` row for a newly registered user when it
  /// does not exist yet. Best-effort: failures are swallowed by the
  /// caller, the row is created again on the next save.
  Future<void> ensureProfileRow({
    required String userId,
    required String email,
    required String name,
  }) async {
    try {
      await _client.from('profiles').upsert({
        'id': userId,
        'email': email,
        'name': name,
      }, onConflict: 'id');
    } catch (_) {
      // Ignored — sign-in/save recreates the row.
    }
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return [for (final item in value) item.toString()];
    }
    return const [];
  }

  static String _friendlyDbError(Object e) {
    final text = e.toString();
    if (text.contains('Failed host lookup') ||
        text.contains('SocketException') ||
        text.contains('Network is unreachable') ||
        text.contains('Connection closed') ||
        text.contains('Connection refused')) {
      return 'Could not reach the server. Check your internet '
          'connection and try again.';
    }
    if (text.contains('PGRST205') ||
        text.contains('Could not find the table')) {
      return 'The database tables are not set up yet. Ask the app '
          'owner to run the Phase 2 SQL migrations in Supabase.';
    }
    if (text.contains('JWT expired') || text.contains('Invalid JWT')) {
      return 'Your session expired. Please sign in again.';
    }
    return 'Could not save your profile. Please try again.';
  }

  /// Maps a `profiles` row to [UserProfile]. Public so it can be
  /// unit-tested without a live database.
  static UserProfile rowToProfile(
    Map<String, dynamic> row, {
    required String fallbackEmail,
  }) {
    return UserProfile(
      name: row['name'] as String? ?? '',
      email: row['email'] as String? ?? fallbackEmail,
      phone: row['phone'] as String?,
      education: row['education'] as String? ?? '',
      experienceYears: (row['experience_years'] as num?)?.toInt() ?? 0,
      skills: _stringList(row['skills']),
      preferredRoles: _stringList(row['preferred_roles']),
      preferredLocations: _stringList(row['preferred_locations']),
      salaryExpectationLpa:
          (row['salary_expectation_lpa'] as num?)?.toDouble() ?? 0,
      workMode: row['work_mode'] as String? ?? 'Hybrid',
      employmentType: row['employment_type'] as String? ?? 'Full-time',
      resumeFileName: row['resume_file_name'] as String?,
      headline: row['headline'] as String?,
    );
  }

  /// Maps [UserProfile] to a `profiles` row. Public so it can be
  /// unit-tested without a live database.
  static Map<String, dynamic> profileToRow(
    String userId,
    UserProfile profile,
  ) {
    return {
      'id': userId,
      'email': profile.email,
      'name': profile.name,
      'phone': profile.phone,
      'education': profile.education,
      'experience_years': profile.experienceYears,
      'skills': profile.skills,
      'preferred_roles': profile.preferredRoles,
      'preferred_locations': profile.preferredLocations,
      'salary_expectation_lpa': profile.salaryExpectationLpa,
      'work_mode': profile.workMode,
      'employment_type': profile.employmentType,
      'resume_file_name': profile.resumeFileName,
      'headline': profile.headline,
    };
  }
}
