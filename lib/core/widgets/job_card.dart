import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/job.dart';
import '../../data/providers/saved_jobs_provider.dart';
import 'match_score_ring.dart';
import 'skill_chip.dart';

/// A job listing card. Tap opens the job details; the bookmark toggles the
/// saved state through Riverpod.
class JobCard extends ConsumerWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.showMatch = true,
  });

  final Job job;
  final VoidCallback onTap;
  final bool showMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Watch the set so the bookmark rebuilds on toggle; the check itself
    // goes through the notifier's isSaved (watching the notifier alone
    // would not rebuild).
    ref.watch(savedJobsProvider);
    final isSaved =
        ref.read(savedJobsProvider.notifier).isSaved(job.id);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            job.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (showMatch)
                          MatchScoreRing(score: job.matchScore, size: 44),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      job.company,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _MetaIcon(
                            icon: Icons.location_on_outlined,
                            label: job.location),
                        _MetaIcon(
                            icon: Icons.work_outline, label: job.type),
                        _MetaIcon(
                            icon: Icons.home_work_outlined, label: job.mode),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      job.salaryLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill in job.skills.take(4))
                          SkillChip(label: skill),
                        if (job.skills.length > 4)
                          SkillChip(label: '+${job.skills.length - 4} more'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Posted ${job.postedLabel} · ${job.provider}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () {
                  final saved = ref
                      .read(savedJobsProvider.notifier)
                      .toggle(job.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        saved
                            ? 'Saved "${job.title}"'
                            : 'Removed "${job.title}" from saved jobs',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                icon: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_border,
                  color: isSaved
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                tooltip: isSaved ? 'Remove from saved' : 'Save job',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaIcon extends StatelessWidget {
  const _MetaIcon({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
