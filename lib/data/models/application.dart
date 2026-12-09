import 'job.dart';

/// The nine application statuses, in pipeline order.
enum ApplicationStatus {
  discovered,
  matched,
  readyToApply,
  applied,
  assessment,
  interview,
  offer,
  rejected,
  withdrawn,
}

extension ApplicationStatusLabel on ApplicationStatus {
  String get label => switch (this) {
        ApplicationStatus.discovered => 'Discovered',
        ApplicationStatus.matched => 'Matched',
        ApplicationStatus.readyToApply => 'Ready to Apply',
        ApplicationStatus.applied => 'Applied',
        ApplicationStatus.assessment => 'Assessment',
        ApplicationStatus.interview => 'Interview',
        ApplicationStatus.offer => 'Offer',
        ApplicationStatus.rejected => 'Rejected',
        ApplicationStatus.withdrawn => 'Withdrawn',
      };
}

/// One tracked job application.
class ApplicationItem {
  const ApplicationItem({
    required this.id,
    required this.job,
    required this.status,
    required this.appliedDate,
    this.notes,
    this.followUpDate,
    this.applicationLink,
  });

  final String id;
  final Job job;
  final ApplicationStatus status;
  final DateTime appliedDate;
  final String? notes;
  final DateTime? followUpDate;

  /// Official application link (null for sample entries).
  final String? applicationLink;

  factory ApplicationItem.fromJson(Map<String, dynamic> json) {
    final jobJson = json['job'];
    return ApplicationItem(
      id: json['id'] as String? ?? '',
      job: jobJson is Map<String, dynamic>
          ? Job.fromJson(jobJson)
          : const Job(
              id: '',
              title: '',
              company: '',
              location: '',
              salaryMinLpa: 0,
              salaryMaxLpa: 0,
              type: '',
              mode: '',
              postedDaysAgo: 0,
              skills: [],
              matchingSkills: [],
              missingSkills: [],
              description: '',
              provider: '',
            ),
      status: ApplicationStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => ApplicationStatus.discovered,
      ),
      appliedDate: DateTime.tryParse(json['appliedDate'] as String? ?? '') ??
          DateTime.now(),
      notes: json['notes'] as String?,
      followUpDate: json['followUpDate'] == null
          ? null
          : DateTime.tryParse(json['followUpDate'] as String),
      applicationLink: json['applicationLink'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'job': job.toJson(),
        'status': status.name,
        'appliedDate': appliedDate.toIso8601String(),
        'notes': notes,
        'followUpDate': followUpDate?.toIso8601String(),
        'applicationLink': applicationLink,
      };

  ApplicationItem copyWith({
    ApplicationStatus? status,
    String? notes,
    DateTime? followUpDate,
    bool clearNotes = false,
    bool clearFollowUpDate = false,
  }) {
    return ApplicationItem(
      id: id,
      job: job,
      status: status ?? this.status,
      appliedDate: appliedDate,
      notes: clearNotes ? null : (notes ?? this.notes),
      followUpDate:
          clearFollowUpDate ? null : (followUpDate ?? this.followUpDate),
      applicationLink: applicationLink,
    );
  }
}
