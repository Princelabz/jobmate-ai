/// Auto-apply rules (Phase 2: persisted locally, applied in Phase 6).
///
/// The rules never submit anything on their own in this phase — they are
/// the user's stated preferences, stored so the settings screen keeps
/// them across restarts.
class AutoApplyRules {
  final bool enabled;
  final int minScore;
  final int maxDaily;
  final int minSalaryLpa;
  final String approvalMode;
  final Set<String> roles;
  final Set<String> locations;

  const AutoApplyRules({
    this.enabled = false,
    this.minScore = 70,
    this.maxDaily = 10,
    this.minSalaryLpa = 3,
    this.approvalMode = 'Ask before each application',
    this.roles = const {'Data Analyst'},
    this.locations = const {'Bengaluru', 'Remote'},
  });

  factory AutoApplyRules.fromJson(Map<String, dynamic> json) {
    List<String> stringList(Object? value) {
      if (value is List) {
        return [for (final item in value) item.toString()];
      }
      return const [];
    }

    return AutoApplyRules(
      enabled: json['enabled'] as bool? ?? false,
      minScore: (json['minScore'] as num?)?.toInt() ?? 70,
      maxDaily: (json['maxDaily'] as num?)?.toInt() ?? 10,
      minSalaryLpa: (json['minSalaryLpa'] as num?)?.toInt() ?? 3,
      approvalMode: json['approvalMode'] as String? ??
          'Ask before each application',
      roles: stringList(json['roles']).toSet(),
      locations: stringList(json['locations']).toSet(),
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'minScore': minScore,
        'maxDaily': maxDaily,
        'minSalaryLpa': minSalaryLpa,
        'approvalMode': approvalMode,
        'roles': roles.toList(),
        'locations': locations.toList(),
      };

  AutoApplyRules copyWith({
    bool? enabled,
    int? minScore,
    int? maxDaily,
    int? minSalaryLpa,
    String? approvalMode,
    Set<String>? roles,
    Set<String>? locations,
  }) {
    return AutoApplyRules(
      enabled: enabled ?? this.enabled,
      minScore: minScore ?? this.minScore,
      maxDaily: maxDaily ?? this.maxDaily,
      minSalaryLpa: minSalaryLpa ?? this.minSalaryLpa,
      approvalMode: approvalMode ?? this.approvalMode,
      roles: roles ?? this.roles,
      locations: locations ?? this.locations,
    );
  }
}
