/// What kind of notification this is. A closed enum (not a free String)
/// so a typo'd type can never slip through silently.
enum NotificationType { job, application, interview, system }

/// A notification. Phase 1: sample items in memory.
/// Phase 7 wires these to Firebase Cloud Messaging.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
    this.read = false,
    this.relatedJobId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime timestamp;
  final bool read;

  /// Sample job this notification is about, when it is about a job
  /// (tapping it can open the job details). Null otherwise.
  final String? relatedJobId;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      type: NotificationType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => NotificationType.system,
      ),
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
              DateTime.now(),
      read: json['read'] as bool? ?? false,
      relatedJobId: json['relatedJobId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'type': type.name,
        'timestamp': timestamp.toIso8601String(),
        'read': read,
        'relatedJobId': relatedJobId,
      };

  NotificationItem copyWith({
    bool? read,
    NotificationType? type,
    String? relatedJobId,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      type: type ?? this.type,
      timestamp: timestamp,
      read: read ?? this.read,
      relatedJobId: relatedJobId ?? this.relatedJobId,
    );
  }
}
