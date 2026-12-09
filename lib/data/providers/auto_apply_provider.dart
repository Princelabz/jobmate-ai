import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auto_apply_rules.dart';
import '../services/local_store.dart';

/// Auto-apply rules, persisted in [LocalStore]. The settings screen
/// edits these; leaving the screen no longer discards them.
///
/// Note: the rules themselves do not submit anything — auto-apply
/// executes only in Phase 6, through authorized integrations and with
/// the user's approval.
class AutoApplyRulesNotifier extends StateNotifier<AutoApplyRules> {
  AutoApplyRulesNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static AutoApplyRules _load(LocalStore store) {
    final json = store.getJson(StoreKeys.autoApply);
    if (json == null) return const AutoApplyRules();
    try {
      return AutoApplyRules.fromJson(json);
    } catch (_) {
      return const AutoApplyRules();
    }
  }

  void _persist() {
    unawaited(_store.setJson(StoreKeys.autoApply, state.toJson()));
  }

  void _update(AutoApplyRules next) {
    state = next;
    _persist();
  }

  void update(AutoApplyRules rules) => _update(rules);

  void setEnabled(bool enabled) =>
      _update(state.copyWith(enabled: enabled));

  void setMinScore(int value) => _update(
        state.copyWith(
          minScore: value < 0 ? 0 : (value > 100 ? 100 : value),
        ),
      );

  void setMaxDaily(int value) =>
      _update(state.copyWith(maxDaily: value < 0 ? 0 : value));

  void setMinSalary(int value) =>
      _update(state.copyWith(minSalaryLpa: value < 0 ? 0 : value));

  void setApprovalMode(String mode) =>
      _update(state.copyWith(approvalMode: mode));

  void toggleRole(String role) {
    final next = Set<String>.from(state.roles);
    if (!next.add(role)) next.remove(role);
    _update(state.copyWith(roles: next));
  }

  void toggleLocation(String location) {
    final next = Set<String>.from(state.locations);
    if (!next.add(location)) next.remove(location);
    _update(state.copyWith(locations: next));
  }
}

final autoApplyProvider =
    StateNotifierProvider<AutoApplyRulesNotifier, AutoApplyRules>(
  (ref) => AutoApplyRulesNotifier(ref.watch(localStoreProvider)),
);
