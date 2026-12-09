import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_item.dart';
import '../services/local_store.dart';

/// Sample notifications (Phase 1: in-memory, seeded once then persisted).
/// Phase 7 replaces these with Firebase Cloud Messaging.
List<NotificationItem> _sampleNotifications() {
  final now = DateTime.now();
  return [
    NotificationItem(
      id: 'notif-001',
      title: 'New high-match job',
      body: 'Junior Data Analyst at DataBridge Analytics matches your '
          'profile at 92%.',
      type: NotificationType.job,
      timestamp: now.subtract(const Duration(hours: 2)),
      relatedJobId: 'job-001',
    ),
    NotificationItem(
      id: 'notif-002',
      title: 'Interview reminder',
      body: 'Technical round for Junior Data Analyst is on Friday, 11 AM.',
      type: NotificationType.interview,
      timestamp: now.subtract(const Duration(hours: 5)),
      relatedJobId: 'job-001',
    ),
    NotificationItem(
      id: 'notif-003',
      title: 'Application update',
      body: 'Your application for Business Analyst moved to Applied.',
      type: NotificationType.application,
      timestamp: now.subtract(const Duration(days: 1)),
      read: true,
      relatedJobId: 'job-004',
    ),
    NotificationItem(
      id: 'notif-004',
      title: 'Offer received',
      body: 'EduSpark has sent an offer for the Data Science Intern role.',
      type: NotificationType.application,
      timestamp: now.subtract(const Duration(days: 2)),
      read: true,
      relatedJobId: 'job-007',
    ),
    NotificationItem(
      id: 'notif-005',
      title: 'Profile tip',
      body: 'Add your resume to unlock AI match scores for every job.',
      type: NotificationType.system,
      timestamp: now.subtract(const Duration(days: 3)),
      read: true,
    ),
  ];
}

/// Notifications, persisted in [LocalStore]. First launch seeds the five
/// sample notifications and persists the seed.
class NotificationsNotifier extends StateNotifier<List<NotificationItem>> {
  NotificationsNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static List<NotificationItem> _load(LocalStore store) {
    final saved = store.getJsonList(StoreKeys.notifications);
    if (saved.isEmpty) {
      final seed = _sampleNotifications();
      unawaited(
        store.setJsonList(
          StoreKeys.notifications,
          [for (final n in seed) n.toJson()],
        ),
      );
      return seed;
    }
    final parsed = <NotificationItem>[];
    for (final json in saved) {
      try {
        parsed.add(NotificationItem.fromJson(json));
      } catch (_) {
        // Skip a corrupt stored entry rather than losing the whole list.
      }
    }
    return parsed;
  }

  void _persist() {
    unawaited(
      _store.setJsonList(
        StoreKeys.notifications,
        [for (final n in state) n.toJson()],
      ),
    );
  }

  /// Adds a notification at the front of the list.
  void add(NotificationItem item) {
    state = [item, ...state];
    _persist();
  }

  /// Returns false when no notification has this id.
  bool delete(String id) {
    if (state.every((n) => n.id != id)) return false;
    state = state.where((n) => n.id != id).toList();
    _persist();
    return true;
  }

  void markRead(String id) {
    state = [
      for (final n in state)
        if (n.id == id) n.copyWith(read: true) else n,
    ];
    _persist();
  }

  void markAllRead() {
    state = [for (final n in state) n.copyWith(read: true)];
    _persist();
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, List<NotificationItem>>(
  (ref) => NotificationsNotifier(ref.watch(localStoreProvider)),
);

final unreadNotificationsProvider = Provider<int>(
  (ref) => ref.watch(notificationsProvider).where((n) => !n.read).length,
);
