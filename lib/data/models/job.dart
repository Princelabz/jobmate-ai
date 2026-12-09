import 'package:intl/intl.dart';

/// Job listing model.
///
/// Phase 1: jobs come from [sampleJobs] and are clearly labelled as sample
/// data. Real listings arrive in Phase 4 via the modular provider system
/// (Adzuna / Jooble) — see docs/ARCHITECTURE.md.
class Job {
  const Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required double salaryMinLpa,
    required double salaryMaxLpa,
    required this.type,
    required this.mode,
    required int postedDaysAgo,
    required this.skills,
    int matchScore = 0,
    required this.matchingSkills,
    required this.missingSkills,
    required this.description,
    required this.provider,
    this.applyUrl,
    this.isSample = true,
    this.isMonthlyStipend = false,
  })  : salaryMinLpa = salaryMinLpa,
        salaryMaxLpa =
            salaryMaxLpa < salaryMinLpa ? salaryMinLpa : salaryMaxLpa,
        postedDaysAgo = postedDaysAgo < 0 ? 0 : postedDaysAgo,
        matchScore = matchScore < 0
            ? 0
            : (matchScore > 100 ? 100 : matchScore);

  final String id;
  final String title;
  final String company;
  final String location;

  /// Salary range in ₹ LPA (lakhs per annum). 0 means "not disclosed".
  /// For [isMonthlyStipend] jobs the values are still stored in LPA and
  /// rendered as a monthly amount by [salaryLabel].
  final double salaryMinLpa;
  final double salaryMaxLpa;

  /// Full-time, Part-time, Internship, Contract.
  final String type;

  /// Remote, Onsite, Hybrid.
  final String mode;

  final int postedDaysAgo;
  final List<String> skills;

  /// Transparent 0–100 match score against the user's resume.
  /// Explainable: derived from matching vs missing skills, role relevance,
  /// location and salary fit — never an arbitrary percentage.
  final int matchScore;
  final List<String> matchingSkills;
  final List<String> missingSkills;

  final String description;

  /// Original job provider (e.g. "Adzuna"). Sample jobs say "Sample data".
  final String provider;

  /// Official application link. Null for sample jobs in Phase 1.
  final String? applyUrl;

  /// True for Phase 1 sample listings. Never present these as real jobs.
  final bool isSample;

  /// True when the pay is a monthly stipend (e.g. internships) rather
  /// than an annual salary — [salaryLabel] renders it per month.
  final bool isMonthlyStipend;

  factory Job.fromJson(Map<String, dynamic> json) {
    List<String> stringList(Object? value) {
      if (value is List) {
        return [for (final item in value) item.toString()];
      }
      return const [];
    }

    return Job(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      company: json['company'] as String? ?? '',
      location: json['location'] as String? ?? '',
      salaryMinLpa: (json['salaryMinLpa'] as num?)?.toDouble() ?? 0,
      salaryMaxLpa: (json['salaryMaxLpa'] as num?)?.toDouble() ?? 0,
      type: json['type'] as String? ?? '',
      mode: json['mode'] as String? ?? '',
      postedDaysAgo: (json['postedDaysAgo'] as num?)?.toInt() ?? 0,
      skills: stringList(json['skills']),
      matchScore: (json['matchScore'] as num?)?.toInt() ?? 0,
      matchingSkills: stringList(json['matchingSkills']),
      missingSkills: stringList(json['missingSkills']),
      description: json['description'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      applyUrl: json['applyUrl'] as String?,
      isSample: json['isSample'] as bool? ?? true,
      isMonthlyStipend: json['isMonthlyStipend'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'company': company,
        'location': location,
        'salaryMinLpa': salaryMinLpa,
        'salaryMaxLpa': salaryMaxLpa,
        'type': type,
        'mode': mode,
        'postedDaysAgo': postedDaysAgo,
        'skills': skills,
        'matchScore': matchScore,
        'matchingSkills': matchingSkills,
        'missingSkills': missingSkills,
        'description': description,
        'provider': provider,
        'applyUrl': applyUrl,
        'isSample': isSample,
        'isMonthlyStipend': isMonthlyStipend,
      };

  String get salaryLabel {
    if (isMonthlyStipend) {
      return '₹${_monthly(salaryMinLpa)} – ₹${_monthly(salaryMaxLpa)} / month';
    }
    if (salaryMinLpa <= 0 && salaryMaxLpa <= 0) return 'Not disclosed';
    if (salaryMaxLpa <= 0) return '₹${_lpa(salaryMinLpa)} LPA';
    if (salaryMinLpa <= 0) return 'Not disclosed';
    final String min = _lpa(salaryMinLpa);
    final String max = _lpa(salaryMaxLpa);
    return '₹$min – $max LPA';
  }

  static String _lpa(double value) {
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  /// Renders an LPA value as a monthly amount (e.g. 1.8 LPA → 15,000).
  static String _monthly(double lpa) {
    return NumberFormat('#,##0').format((lpa * 100000 / 12).round());
  }

  String get postedLabel {
    if (postedDaysAgo <= 0) return 'Today';
    if (postedDaysAgo == 1) return 'Yesterday';
    return '$postedDaysAgo days ago';
  }
}
