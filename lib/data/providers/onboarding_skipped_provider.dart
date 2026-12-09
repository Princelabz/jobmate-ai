import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_store.dart';

/// Whether the user skipped onboarding ("Skip for now" on profile
/// setup). Persisted in [LocalStore] so the router's onboarding gate
/// does not re-trigger on every launch for a user who chose to skip.
class OnboardingSkippedNotifier extends StateNotifier<bool> {
  OnboardingSkippedNotifier(this._store)
      : super(_store.getBool(StoreKeys.onboardingSkipped) ?? false);

  final LocalStore _store;

  void markSkipped() {
    state = true;
    unawaited(_store.setBool(StoreKeys.onboardingSkipped, true));
  }
}

final onboardingSkippedProvider =
    StateNotifierProvider<OnboardingSkippedNotifier, bool>(
  (ref) => OnboardingSkippedNotifier(ref.watch(localStoreProvider)),
);
