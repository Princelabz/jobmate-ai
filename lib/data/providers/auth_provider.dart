import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// True while the app is handling a password-reset link: Supabase
/// emits a `passwordRecovery` event and signs the user in with a
/// recovery session. The router sends the user to `/reset-password`
/// instead of `/home` while this is set.
final passwordRecoveryProvider = StateProvider<bool>((ref) => false);

/// Authentication state.
///
/// The [AuthService] is Supabase Auth (Phase 2). The notifier starts
/// from the service's remembered session, so a restart keeps the user
/// signed in, and subscribes to Supabase auth events so sign-out,
/// token refresh and password recovery update the app immediately.
/// Every method throws [AuthFailure] on failure — screens show the
/// message to the user.
class AuthNotifier extends StateNotifier<UserProfile?> {
  AuthNotifier(this._service, this._ref) : super(_service.currentUser) {
    // In cloud mode the synchronous currentUser only carries the auth
    // metadata; fetch the full profiles row and refresh the state.
    final service = _service;
    if (service is SupabaseAuthService) {
      unawaited(service.refreshProfile().then((profile) {
        // The startup fetch has settled: the router may now judge
        // profile completeness. Until this flips, the state is the
        // auth-metadata stub (no education/skills) and must not be
        // treated as an incomplete profile — doing so sends a user
        // with a complete profile to the empty profile-setup form,
        // where the screen snapshots the stale profile in initState
        // and never recovers.
        isInitialLoadDone = true;
        if (profile != null) state = profile;
      }, onError: (_) {
        // Fetch failed (e.g. offline): mark loaded so the router
        // stops waiting; the half-loaded profile is all we have.
        isInitialLoadDone = true;
      }));
      _subscription = service.authStateChanges.listen((authState) {
        switch (authState.event) {
          case AuthChangeEvent.signedIn:
            unawaited(service.refreshProfile().then((profile) {
              if (profile != null) state = profile;
            }));
          case AuthChangeEvent.signedOut:
            state = null;
            _ref.read(passwordRecoveryProvider.notifier).state = false;
          case AuthChangeEvent.passwordRecovery:
            _ref.read(passwordRecoveryProvider.notifier).state = true;
          case AuthChangeEvent.userUpdated:
            unawaited(service.refreshProfile().then((profile) {
              if (profile != null) state = profile;
            }));
          default:
            // tokenRefreshed, mfaChallengeVerified, initialSession and
            // the deprecated userDeleted: nothing to do.
            break;
        }
      });
    } else {
      // Non-cloud auth carries the full profile synchronously.
      isInitialLoadDone = true;
    }
  }

  final AuthService _service;
  final Ref _ref;

  /// True once the startup profile fetch has settled (see above).
  bool isInitialLoadDone = false;
  StreamSubscription<AuthState>? _subscription;

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  bool get isSignedIn => state != null;

  /// The signed-in user's Supabase Auth id, or null when signed out.
  String? get currentUserId => _service.currentUserId;

  Future<void> signIn(String email, String password) async {
    state = await _service.signIn(email: email, password: password);
  }

  Future<void> register(
    String name,
    String email,
    String password,
  ) async {
    state = await _service.register(
      name: name,
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _service.signOut();
    state = null;
  }

  Future<void> sendPasswordReset(String email) =>
      _service.sendPasswordReset(email);

  /// Sets the new password after following a reset link, then clears
  /// the recovery flag so the router takes the user home.
  Future<void> updatePassword(String newPassword) async {
    await _service.updatePassword(newPassword);
    _ref.read(passwordRecoveryProvider.notifier).state = false;
  }

  /// Updates the profile in state and persists it through the auth
  /// service (Supabase `profiles` + `skills` + `job_preferences`).
  Future<void> updateProfile(UserProfile profile) async {
    state = profile;
    await _service.saveProfile(profile);
  }

  void setResumeFileName(String fileName) {
    if (state == null) return;
    final updated = state!.copyWith(resumeFileName: fileName);
    state = updated;
    unawaited(_service.saveProfile(updated));
  }

  /// Clears the stored resume file name (used after deleting the
  /// uploaded resume from Storage).
  Future<void> clearResumeFileName() async {
    if (state == null) return;
    final updated = state!.copyWith(clearResumeFileName: true);
    state = updated;
    await _service.saveProfile(updated);
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, UserProfile?>(
  (ref) => AuthNotifier(ref.watch(authServiceProvider), ref),
);

/// Convenience: true when a profile exists.
final isSignedInProvider = Provider<bool>(
  (ref) => ref.watch(authProvider) != null,
);
