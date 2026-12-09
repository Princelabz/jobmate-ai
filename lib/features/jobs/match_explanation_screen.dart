import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/match_score_ring.dart';
import '../../core/widgets/skill_chip.dart';
import '../../data/providers/jobs_provider.dart';
import '../../data/services/match_service.dart';

/// AI job match explanation.
///
/// The score is explainable: matching skills, missing skills, eligibility
/// gaps and the reasons for the recommendation — never an arbitrary
/// percentage. Everything is computed by [jobMatchProvider] from the
/// signed-in user's real profile skills; when the profile has no skills
/// the job's sample score is shown and flagged as such.
class MatchExplanationScreen extends ConsumerWidget {
  const MatchExplanationScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final job = ref.watch(jobByIdProvider(jobId));
    if (job == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Job not found',
          message: 'This listing may have been removed.',
          actionLabel: 'Browse jobs',
          onAction: () => context.go('/search'),
        ),
      );
    }

    final match = ref.watch(jobMatchProvider(jobId));

    return Scaffold(
      appBar: AppBar(title: const Text('Why this job matches')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  MatchScoreRing(score: match.score, size: 120),
                  const SizedBox(height: 12),
                  Text(
                    job.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${job.company} · ${job.location}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'How the score is calculated',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              match.isSampleScore
                  ? 'Sample score — add skills to your profile for a '
                      'score computed from your resume.'
                  : 'On-device match — computed from your profile, not an '
                      'AI percentage. The 0–100 score combines skill '
                      'compatibility, role relevance, location fit and '
                      'salary fit.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _SkillSection(
              title: 'Matching skills (${match.matchingSkills.length})',
              skills: match.matchingSkills,
              color: const Color(0xFF10B981),
              emptyText: 'No direct skill matches yet.',
            ),
            _SkillSection(
              title: 'Missing skills (${match.missingSkills.length})',
              skills: match.missingSkills,
              color: const Color(0xFFF59E0B),
              emptyText: 'You match every listed skill — nice work.',
            ),
            Text(
              'Eligibility gaps',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: match.missingSkills.isEmpty
                    ? const Text('No eligibility gaps found for this role.')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final skill in match.missingSkills)
                            Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.warning_amber_outlined,
                                    size: 18,
                                    color: Color(0xFFF59E0B),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Add "$skill" to your profile or '
                                      'learn it to raise your match.',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Why we recommended it',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: match.reasons.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No breakdown available for a sample score — add '
                        'skills to your profile to see why this job was '
                        'recommended.',
                      ),
                    )
                  : Column(
                      children: [
                        for (final reason in match.reasons)
                          ListTile(
                            leading: Icon(
                              reason.met
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                              color: reason.met
                                  ? const Color(0xFF10B981)
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            title: Text(reason.label),
                            dense: true,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillSection extends StatelessWidget {
  const _SkillSection({
    required this.title,
    required this.skills,
    required this.color,
    required this.emptyText,
  });

  final String title;
  final List<String> skills;
  final Color color;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (skills.isEmpty)
          Text(
            emptyText,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in skills) SkillChip(label: skill),
            ],
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
