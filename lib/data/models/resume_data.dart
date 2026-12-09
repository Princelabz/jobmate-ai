/// Parsed resume data.
///
/// Phase 1: produced from a simulated pick + the sample resume, so the
/// user can review and correct it. Real AI parsing arrives in Phase 3.
/// Nothing here is invented — every field is either extracted from the
/// sample resume or left empty for the user to fill in.
class ResumeData {
  const ResumeData({
    required this.fileName,
    this.fileSizeKb,
    this.summary = '',
    this.skills = const [],
    this.education = const [],
    this.experience = const [],
    this.projects = const [],
    this.certifications = const [],
    this.tools = const [],
  });

  final String fileName;
  final int? fileSizeKb;
  final String summary;
  final List<String> skills;
  final List<String> education;
  final List<String> experience;
  final List<String> projects;
  final List<String> certifications;
  final List<String> tools;

  factory ResumeData.fromJson(Map<String, dynamic> json) {
    List<String> stringList(Object? value) {
      if (value is List) {
        return [for (final item in value) item.toString()];
      }
      return const [];
    }

    return ResumeData(
      fileName: json['fileName'] as String? ?? '',
      fileSizeKb: (json['fileSizeKb'] as num?)?.toInt(),
      summary: json['summary'] as String? ?? '',
      skills: stringList(json['skills']),
      education: stringList(json['education']),
      experience: stringList(json['experience']),
      projects: stringList(json['projects']),
      certifications: stringList(json['certifications']),
      tools: stringList(json['tools']),
    );
  }

  Map<String, dynamic> toJson() => {
        'fileName': fileName,
        'fileSizeKb': fileSizeKb,
        'summary': summary,
        'skills': skills,
        'education': education,
        'experience': experience,
        'projects': projects,
        'certifications': certifications,
        'tools': tools,
      };

  ResumeData copyWith({
    String? summary,
    List<String>? skills,
    List<String>? education,
    List<String>? experience,
    List<String>? projects,
    List<String>? certifications,
    List<String>? tools,
  }) {
    return ResumeData(
      fileName: fileName,
      fileSizeKb: fileSizeKb,
      summary: summary ?? this.summary,
      skills: skills ?? this.skills,
      education: education ?? this.education,
      experience: experience ?? this.experience,
      projects: projects ?? this.projects,
      certifications: certifications ?? this.certifications,
      tools: tools ?? this.tools,
    );
  }
}
