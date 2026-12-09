import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_store.dart';

/// Which notification categories the user wants. Persisted in
/// [LocalStore]; all on by default. The Settings screen edits these.
class NotificationPrefs {
  final bool jobAlerts;
  final bool applicationUpdates;
  final bool interviewReminders;

  const NotificationPrefs({
    this.jobAlerts = true,
    this.applicationUpdates = true,
    this.interviewReminders = true,
  });

  factory NotificationPrefs.fromJson(Map<String, dynamic> json) {
    return NotificationPrefs(
      jobAlerts: json['jobAlerts'] as bool? ?? true,
      applicationUpdates: json['applicationUpdates'] as bool? ?? true,
      interviewReminders: json['interviewReminders'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'jobAlerts': jobAlerts,
        'applicationUpdates': applicationUpdates,
        'interviewReminders': interviewReminders,
      };

  NotificationPrefs copyWith({
    bool? jobAlerts,
    bool? applicationUpdates,
    bool? interviewReminders,
  }) {
    return NotificationPrefs(
      jobAlerts: jobAlerts ?? this.jobAlerts,
      applicationUpdates: applicationUpdates ?? this.applicationUpdates,
      interviewReminders: interviewReminders ?? this.interviewReminders,
    );
  }
}

class NotificationPrefsNotifier extends StateNotifier<NotificationPrefs> {
  NotificationPrefsNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static NotificationPrefs _load(LocalStore store) {
    final json = store.getJson(StoreKeys.notifPrefs);
    if (json == null) return const NotificationPrefs();
    try {
      return NotificationPrefs.fromJson(json);
    } catch (_) {
      return const NotificationPrefs();
    }
  }

  void _persist() {
    unawaited(_store.setJson(StoreKeys.notifPrefs, state.toJson()));
  }

  void _update(NotificationPrefs next) {
    state = next;
    _persist();
  }

  void setJobAlerts(bool value) =>
      _update(state.copyWith(jobAlerts: value));

  void setApplicationUpdates(bool value) =>
      _update(state.copyWith(applicationUpdates: value));

  void setInterviewReminders(bool value) =>
      _update(state.copyWith(interviewReminders: value));
}

final notificationPrefsProvider =
    StateNotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(
  (ref) => NotificationPrefsNotifier(ref.watch(localStoreProvider)),
);
