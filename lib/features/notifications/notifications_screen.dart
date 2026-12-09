import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/empty_state.dart';
import '../../data/models/application.dart';
import '../../data/models/notification_item.dart';
import '../../data/providers/notifications_provider.dart';
import '../../data/providers/tracker_filter_provider.dart';

/// Notifications (Phase 1: sample items, persisted locally).
/// Phase 7 wires these to Firebase Cloud Messaging.
///
/// Tapping a notification opens where it points: a job notification
/// opens the job, an application one opens the tracker, an interview
/// one opens the tracker filtered to interviews, and a system one
/// shows its full text in a dialog. Swipe a notification away to
/// delete it.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _iconFor(NotificationType type) {
    return switch (type) {
      NotificationType.job => Icons.work_outline,
      NotificationType.application => Icons.track_changes_outlined,
      NotificationType.interview => Icons.event_outlined,
      NotificationType.system => Icons.info_outline,
    };
  }

  void _onTap(
    BuildContext context,
    WidgetRef ref,
    NotificationItem notification,
  ) {
    ref.read(notificationsProvider.notifier).markRead(notification.id);
    switch (notification.type) {
      case NotificationType.job:
        final jobId = notification.relatedJobId;
        if (jobId != null) context.go('/home/job/$jobId');
      case NotificationType.application:
        context.go('/applications');
      case NotificationType.interview:
        ref.read(trackerFilterProvider.notifier).state =
            ApplicationStatus.interview;
        context.go('/applications');
      case NotificationType.system:
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(notification.title),
            content: Text(notification.body),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifications = ref.watch(notificationsProvider);
    final timeFormat = DateFormat('d MMM, h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(notificationsProvider.notifier).markAllRead();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications marked read')),
              );
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notifications.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none_outlined,
              title: 'No notifications',
              message: 'You are all caught up.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return Dismissible(
                  key: ValueKey(notification.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                    ),
                  ),
                  onDismissed: (_) {
                    ref
                        .read(notificationsProvider.notifier)
                        .delete(notification.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Notification deleted.'),
                      ),
                    );
                  },
                  child: Card(
                    color: notification.read
                        ? null
                        : theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.4),
                    child: ListTile(
                      onTap: () => _onTap(context, ref, notification),
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          _iconFor(notification.type),
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        notification.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: notification.read
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(notification.body),
                          const SizedBox(height: 4),
                          Text(
                            timeFormat.format(notification.timestamp),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      trailing: notification.read
                          ? null
                          : Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
