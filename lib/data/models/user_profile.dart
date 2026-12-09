/// The signed-in user's profile, collected during onboarding.
///
/// Phase 1: stored in memory via [AuthNotifier]. Persisted to PostgreSQL
/// via Supabase Auth in Phase 2.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    this.phone,
    this.education = '',
    this.experienceYears = 0,
    this.skills = const [],
    this.preferredRoles = const [],
    this.preferredLocations = const [],
    this.salaryExpectationLpa = 0,
    this.workMode = 'Hybrid',
    this.employmentType = 'Full-time',
    this.resumeFileName,
    this.headline,
  });

  final String name;
  final String email;
  final String? phone;
  final String education;
  final int experienceYears;
  final List<String> skills;
  final List<String> preferredRoles;
  final List<String> preferredLocations;
  final double salaryExpectationLpa;
  final String workMode;
  final String employmentType;
  final String? resumeFileName;
  final String? headline;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    List<String> stringList(Object? value) {
      if (value is List) {
        return [for (final item in value) item.toString()];
      }
      return const [];
    }

    return UserProfile(
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      education: json['education'] as String? ?? '',
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 0,
      skills: stringList(json['skills']),
      preferredRoles: stringList(json['preferredRoles']),
      preferredLocations: stringList(json['preferredLocations']),
      salaryExpectationLpa:
          (json['salaryExpectationLpa'] as num?)?.toDouble() ?? 0,
      workMode: json['workMode'] as String? ?? 'Hybrid',
      employmentType: json['employmentType'] as String? ?? 'Full-time',
      resumeFileName: json['resumeFileName'] as String?,
      headline: json['headline'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'education': education,
        'experienceYears': experienceYears,
        'skills': skills,
        'preferredRoles': preferredRoles,
        'preferredLocations': preferredLocations,
        'salaryExpectationLpa': salaryExpectationLpa,
        'workMode': workMode,
        'employmentType': employmentType,
        'resumeFileName': resumeFileName,
        'headline': headline,
      };

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? education,
    int? experienceYears,
    List<String>? skills,
    List<String>? preferredRoles,
    List<String>? preferredLocations,
    double? salaryExpectationLpa,
    String? workMode,
    String? employmentType,
    String? resumeFileName,
    String? headline,
    bool clearPhone = false,
    bool clearResumeFileName = false,
    bool clearHeadline = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: clearPhone ? null : (phone ?? this.phone),
      education: education ?? this.education,
      experienceYears: experienceYears ?? this.experienceYears,
      skills: skills ?? this.skills,
      preferredRoles: preferredRoles ?? this.preferredRoles,
      preferredLocations: preferredLocations ?? this.preferredLocations,
      salaryExpectationLpa:
          salaryExpectationLpa ?? this.salaryExpectationLpa,
      workMode: workMode ?? this.workMode,
      employmentType: employmentType ?? this.employmentType,
      resumeFileName: clearResumeFileName
          ? null
          : (resumeFileName ?? this.resumeFileName),
      headline: clearHeadline ? null : (headline ?? this.headline),
    );
  }

  /// Completion percentage used by the profile screen — counts all 13
  /// profile fields. A non-empty string / non-empty list / number > 0 /
  /// non-null value counts as complete.
  int get completionPercent {
    var filled = 0;
    var total = 0;
    void check(bool value) {
      total++;
      if (value) filled++;
    }

    check(name.isNotEmpty);
    check(email.isNotEmpty);
    check(phone != null && phone!.isNotEmpty);
    check(headline != null && headline!.isNotEmpty);
    check(education.isNotEmpty);
    check(skills.isNotEmpty);
    check(preferredRoles.isNotEmpty);
    check(preferredLocations.isNotEmpty);
    check(experienceYears > 0);
    check(workMode.isNotEmpty);
    check(employmentType.isNotEmpty);
    check(salaryExpectationLpa > 0);
    check(resumeFileName != null && resumeFileName!.isNotEmpty);
    return total == 0 ? 0 : (filled * 100 / total).round();
  }
}
