import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/backend_config.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';

/// Thrown by [AuthService] methods when sign-in, registration or a
/// password reset cannot be completed. The [message] is safe to show to
/// the user as-is.
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Authentication contract — Phase 2: real Supabase Auth only. There
/// is no local-accounts fallback: when Supabase is not configured,
/// every method fails with a clear message saying so.
abstract class AuthService {
  Future<UserProfile> signIn({
    required String email,
    required String password,
  });
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);

  /// Sets a new password for the signed-in user (used after following
  /// a password-reset link — Supabase emits a `passwordRecovery`
  /// auth event and the user is signed in with a recovery session).
  Future<void> updatePassword(String newPassword);

  /// Persists profile edits (called by [AuthNotifier.updateProfile]).
  Future<void> saveProfile(UserProfile profile);

  /// The signed-in user's full profile, or null when signed out.
  UserProfile? get currentUser;

  /// The signed-in user's Supabase Auth id (UUID), or null when
  /// signed out. Storage paths and row ownership use this id.
  String? get currentUserId;

  /// Raw Supabase auth events (sign-in, sign-out, password recovery,
  /// token refresh). The notifier subscribes to keep app state in sync
  /// with the stored session.
  Stream<AuthState> get authStateChanges;

  bool get usesCloud;
}

/// Friendly, user-facing text for Supabase auth errors. Raw Supabase
/// messages are technical ("Invalid login credentials") or leak
/// details; the mapping keeps the meaning and drops the jargon.
String friendlyAuthError(Object e) {
  if (e is AuthException) {
    final message = e.message;
    if (message.contains('Invalid login credentials')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (message.contains('User already registered') ||
        message.contains('already registered')) {
      return 'An account with this email already exists. '
          'Try signing in.';
    }
    if (message.contains('Email not confirmed')) {
      return 'Please confirm your email first — check your inbox for '
          'the confirmation link, then sign in.';
    }
    if (message.contains('Password should be at least')) {
      return 'Password must be at least 6 characters.';
    }
    if (message.contains('Unable to validate email address')) {
      return 'Enter a valid email address.';
    }
    if (message.contains('Email rate limit exceeded') ||
        message.contains('rate limit')) {
      return 'Too many attempts. Please wait a few minutes and try '
          'again.';
    }
    if (message.contains('Failed host lookup') ||
        message.contains('SocketException') ||
        message.contains('Network is unreachable') ||
        message.contains('Connection closed') ||
        message.contains('Connection refused')) {
      return 'Could not reach the server. Check your internet '
          'connection and try again.';
    }
    return message;
  }
  if (e is AuthFailure) return e.message;
  final text = e.toString();
  if (text.contains('Failed host lookup') ||
      text.contains('SocketException') ||
      text.contains('Network is unreachable') ||
      text.contains('Connection closed') ||
      text.contains('Connection refused')) {
    return 'Could not reach the server. Check your internet '
        'connection and try again.';
  }
  return 'Something went wrong. Please try again.';
}

/// Cloud accounts via Supabase Auth + the `profiles` table (plus the
/// `skills` and `job_preferences` tables — see [ProfileRepository]).
///
/// The synchronous [currentUser] getter can only read what Supabase
/// Auth already holds in memory (email + name from user metadata);
/// the full profile row is fetched by [refreshProfile] and cached —
/// sign-in and registration populate the cache, and [AuthNotifier]
/// refreshes it on startup and on every auth event.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService([SupabaseClient? client, ProfileRepository? profiles])
      : _injectedClient = client,
        _profiles = profiles ?? ProfileRepository(client);

  final SupabaseClient? _injectedClient;
  final ProfileRepository _profiles;
  UserProfile? _cachedProfile;

  /// Where Supabase email links (confirmation, password reset) send
  /// the user back to: this app's own address, derived from the page
  /// the app is running on — `https://princelabz.github.io/jobmate-ai/`
  /// on the hosted deployment, `http://localhost:8321/` in local
  /// previews. Stated explicitly because relying on the project's
  /// Site URL sent confirmation links to the bare Pages root (verified
  /// live 9 Dec 2026 — the link landed on a GitHub Pages 404 page).
  /// Must stay in the dashboard's allowed Redirect URLs.
  static String get _emailRedirectUrl {
    final base = Uri.base;
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return '${base.origin}$path';
  }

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

  @override
  bool get usesCloud => true;

  @override
  String? get currentUserId => _safeCurrentUser()?.id;

  @override
  Stream<AuthState> get authStateChanges {
    final injected = _injectedClient;
    if (injected != null) {
      return injected.auth.onAuthStateChange;
    }
    if (!BackendConfig.isConfigured) return const Stream.empty();
    return Supabase.instance.client.auth.onAuthStateChange;
  }

  @override
  UserProfile? get currentUser {
    final cached = _cachedProfile;
    if (cached != null) return cached;
    final user = _safeCurrentUser();
    if (user == null) return null;
    final metadata = user.userMetadata;
    return UserProfile(
      name: metadata?['name'] as String? ??
          metadata?['full_name'] as String? ??
          '',
      email: user.email ?? '',
    );
  }

  User? _safeCurrentUser() {
    try {
      return _client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// Fetches the `profiles` row for the signed-in user and caches it.
  /// Returns a blank profile (email only) when the row does not exist
  /// yet, and null when nobody is signed in.
  Future<UserProfile?> refreshProfile() async {
    final user = _safeCurrentUser();
    if (user == null) {
      _cachedProfile = null;
      return null;
    }
    final profile = await _fetchProfile(user);
    _cachedProfile = profile;
    return profile;
  }

  Future<UserProfile> _fetchProfile(User user) async {
    final name = user.userMetadata?['name'] as String? ??
        user.userMetadata?['full_name'] as String? ??
        '';
    try {
      final profile = await _profiles.fetchProfile(
        userId: user.id,
        email: user.email ?? '',
        name: name,
      );
      // First sign-in after registration: make sure the row exists so
      // later reads and RLS-protected writes always find it.
      if (profile.name.isEmpty && profile.education.isEmpty) {
        unawaited(
          _profiles.ensureProfileRow(
            userId: user.id,
            email: user.email ?? '',
            name: name,
          ),
        );
      }
      return profile;
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    }
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthFailure('Sign-in failed. Please try again.');
      }
      final profile = await _fetchProfile(user);
      _cachedProfile = profile;
      return profile;
    } on AuthException catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    }
  }

  @override
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: _emailRedirectUrl,
        data: {'name': name.trim()},
      );
      // No session means Supabase is waiting for email confirmation:
      // the account exists but the user is NOT signed in. Say so
      // plainly instead of pretending the sign-up signed them in.
      if (res.session == null) {
        throw const AuthFailure(
          'Account created. Check your email and tap the confirmation '
          'link, then sign in.',
        );
      }
      final user = res.user;
      final profile = UserProfile(
        name: name.trim(),
        email: email.trim(),
        education: '',
        skills: const [],
      );
      if (user != null) {
        await _profiles.ensureProfileRow(
          userId: user.id,
          email: email.trim(),
          name: name.trim(),
        );
        _cachedProfile = profile;
      }
      return profile;
    } on AuthException catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    } finally {
      _cachedProfile = null;
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      // Explicit redirect: relying on the project's Site URL sent
      // confirmation links to the bare Pages root (verified live
      // 9 Dec 2026 — the link landed on a GitHub Pages 404), so the
      // app states the address itself. Must stay in the dashboard's
      // allowed Redirect URLs.
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: _emailRedirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    } catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    } catch (e) {
      throw AuthFailure(friendlyAuthError(e));
    }
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final user = _safeCurrentUser();
    if (user == null) {
      throw const AuthFailure('You are not signed in.');
    }
    _cachedProfile = profile;
    await _profiles.saveProfile(userId: user.id, profile: profile);
  }
}

/// The active auth service: Phase 2 uses Supabase Auth only. When the
/// backend is not configured the service fails every call with a clear
/// message — there is no local-accounts fallback.
final authServiceProvider = Provider<AuthService>(
  (ref) => SupabaseAuthService(),
);

/// True once Supabase URL + publishable key are supplied in `.env`.
final isCloudConfiguredProvider = Provider<bool>(
  (ref) => BackendConfig.isConfigured,
);
