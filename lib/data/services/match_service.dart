import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/jobs_provider.dart';

/// One human-readable reason behind a match score.
class MatchReason {
  final String label;
  final bool met;
  const MatchReason(this.label, this.met);
}

/// A match score computed against the signed-in user's profile — never
/// an arbitrary percentage. When there is no profile (or it has no
/// skills) the job's sample score is shown and flagged as such.
class JobMatch {
  final int score;
  final List<String> matchingSkills;
  final List<String> missingSkills;
  final List<MatchReason> reasons;
  final bool isSampleScore;

  const JobMatch({
    required this.score,
    required this.matchingSkills,
    required this.missingSkills,
    required this.reasons,
    this.isSampleScore = false,
  });
}

/// Scores a job against a profile:
/// - up to 70 points for the share of required skills the user has,
/// - 10 for a preferred role appearing in the job title,
/// - 10 for a preferred location (or Remote work when the user wants it),
/// - 10 when the salary meets the user's expectation.
JobMatch computeMatch(UserProfile? profile, Job job) {
  if (profile == null || profile.skills.isEmpty) {
    return JobMatch(
      score: job.matchScore,
      matchingSkills: job.matchingSkills,
      missingSkills: job.missingSkills,
      reasons: const [],
      isSampleScore: true,
    );
  }

  final profileSkills = {
    for (final skill in profile.skills) skill.toLowerCase(),
  };
  final matching = <String>[];
  final missing = <String>[];
  for (final skill in job.skills) {
    if (profileSkills.contains(skill.toLowerCase())) {
      matching.add(skill);
    } else {
      missing.add(skill);
    }
  }

  final skillPoints = job.skills.isEmpty
      ? 0
      : (matching.length / job.skills.length * 70).round();
  final roleFit = profile.preferredRoles.any(
    (role) => job.title.toLowerCase().contains(
      role.toLowerCase().split(' ').first,
    ),
  );
  final locationFit = profile.preferredLocations.contains(job.location) ||
      (job.mode == 'Remote' && profile.workMode == 'Remote');
  final salaryFit = profile.salaryExpectationLpa <= 0 ||
      job.salaryMaxLpa >= profile.salaryExpectationLpa;
  final score = (skillPoints +
          (roleFit ? 10 : 0) +
          (locationFit ? 10 : 0) +
          (salaryFit ? 10 : 0))
      .clamp(0, 100);

  return JobMatch(
    score: score,
    matchingSkills: matching,
    missingSkills: missing,
    reasons: [
      MatchReason('Matches your preferred roles', roleFit),
      MatchReason('${job.location} is in your preferred locations',
          locationFit),
      MatchReason('Salary fits your expectations', salaryFit),
      MatchReason(
        'You match ${matching.length} of ${job.skills.length} '
        'required skills',
        matching.isNotEmpty,
      ),
    ],
  );
}

/// The computed match for one job, re-computed whenever the job or the
/// signed-in profile changes. Unknown job id → a zero score.
final jobMatchProvider = Provider.family<JobMatch, String>((ref, jobId) {
  final job = ref.watch(jobByIdProvider(jobId));
  final profile = ref.watch(authProvider);
  if (job == null) {
    return const JobMatch(
      score: 0,
      matchingSkills: [],
      missingSkills: [],
      reasons: [],
    );
  }
  return computeMatch(profile, job);
});
