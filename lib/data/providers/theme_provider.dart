import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_store.dart';

/// Theme mode state, persisted in [LocalStore]. The Settings screen
/// switches between light, dark and system — the whole app rebuilds
/// through [MaterialApp.router]'s `themeMode`.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static ThemeMode _load(LocalStore store) {
    return switch (store.getString(StoreKeys.themeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  void setMode(ThemeMode mode) {
    state = mode;
    unawaited(
      _store.setString(
        StoreKeys.themeMode,
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system',
        },
      ),
    );
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref.watch(localStoreProvider)),
);
