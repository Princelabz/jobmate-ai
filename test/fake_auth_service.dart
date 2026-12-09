import 'dart:async';

import 'package:jobmate_ai/data/models/user_profile.dart';
import 'package:jobmate_ai/data/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// In-memory fake [AuthService] for tests only — never used by the app.
///
/// Phase 2 removed the local-accounts implementation from the app
/// (real Supabase Auth only), so tests that used to exercise it now
/// run against this fake, which keeps the same observable behaviour:
/// register / sign-in / wrong password / unknown email / duplicate
/// registration / session persistence across containers that share one
/// instance.
class FakeAuthService implements AuthService {
  FakeAuthService({this.requireEmailConfirmation = false});

  /// When true, [register] throws the same "check your email"
  /// failure the real service throws while email confirmation is
  /// pending, and never signs the user in.
  final bool requireEmailConfirmation;

  final Map<String, _FakeAccount> _accounts = {};
  UserProfile? _current;

  @override
  bool get usesCloud => false;

  @override
  UserProfile? get currentUser => _current;

  @override
  String? get currentUserId =>
      _current == null ? null : 'fake-user-${_current!.email}';

  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();

  @override
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthFailure(
        'An account with this email already exists. Try signing in.',
      );
    }
    final profile = UserProfile(
      name: name.trim(),
      email: email.trim(),
      education: '',
      skills: const [],
    );
    _accounts[key] = _FakeAccount(password: password, profile: profile);
    if (requireEmailConfirmation) {
      throw const AuthFailure(
        'Account created. Check your email and tap the confirmation '
        'link, then sign in.',
      );
    }
    _current = profile;
    return profile;
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    final account = _accounts[key];
    if (account == null) {
      throw const AuthFailure(
        'No account found for this email. Please register first.',
      );
    }
    if (account.password != password) {
      throw const AuthFailure('Incorrect email or password. '
          'Please try again.');
    }
    _current = account.profile;
    return account.profile;
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    final key = email.trim().toLowerCase();
    if (!_accounts.containsKey(key)) {
      throw const AuthFailure('No account found for this email.');
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    final current = _current;
    if (current == null) {
      throw const AuthFailure('You are not signed in.');
    }
    final key = current.email.toLowerCase();
    final account = _accounts[key];
    if (account != null) {
      _accounts[key] =
          _FakeAccount(password: newPassword, profile: account.profile);
    }
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final current = _current;
    if (current == null) return;
    final key = current.email.toLowerCase();
    final account = _accounts[key];
    if (account != null) {
      _accounts[key] =
          _FakeAccount(password: account.password, profile: profile);
    }
    _current = profile;
  }
}

class _FakeAccount {
  _FakeAccount({required this.password, required this.profile});

  final String password;
  final UserProfile profile;
}
