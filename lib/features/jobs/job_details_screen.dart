import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/match_score_ring.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/sample_data_banner.dart';
import '../../core/widgets/skill_chip.dart';
import '../../data/providers/applications_provider.dart';
import '../../data/providers/jobs_provider.dart';
import '../../data/providers/saved_jobs_provider.dart';

/// Job details: full description, match ring, skills, provider and
/// actions. "Apply" records the job in the tracker as "Ready to Apply"
/// — nothing is submitted in Phase 1 (auto-apply is Phase 6, and only
/// ever through authorized integrations).
class JobDetailsScreen extends ConsumerWidget {
  const JobDetailsScreen({super.key, required this.jobId});

  final String jobId;

  String _baseOf(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/home')) return '/home';
    if (location.startsWith('/saved')) return '/saved';
    return '/search';
  }

  Future<void> _openApplyUrl(BuildContext context, String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the link.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the link.')),
        );
      }
    }
  }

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

    final base = _baseOf(context);
    // Watch the set so the bookmark rebuilds on toggle; the check itself
    // goes through the notifier's isSaved.
    ref.watch(savedJobsProvider);
    final isSaved =
        ref.read(savedJobsProvider.notifier).isSaved(job.id);
    final alreadyTracked = ref.watch(applicationsProvider).any(
          (a) => a.job.id == job.id,
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job details'),
        actions: [
          IconButton(
            onPressed: () {
              final saved =
                  ref.read(savedJobsProvider.notifier).toggle(job.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    saved ? 'Job saved' : 'Removed from saved jobs',
                  ),
                ),
              );
            },
            icon: Icon(
              isSaved ? Icons.bookmark : Icons.bookmark_border,
            ),
            tooltip: isSaved ? 'Remove from saved' : 'Save job',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SampleDataBanner(compact: true),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        job.company,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                MatchScoreRing(score: job.matchScore, size: 64),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(icon: Icons.location_on_outlined, label: job.location),
                _InfoChip(icon: Icons.work_outline, label: job.type),
                _InfoChip(icon: Icons.home_work_outlined, label: job.mode),
                _InfoChip(
                    icon: Icons.currency_rupee, label: job.salaryLabel),
                _InfoChip(
                    icon: Icons.schedule_outlined,
                    label: 'Posted ${job.postedLabel}'),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'About this role',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(job.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            Text(
              'Required skills',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in job.skills) SkillChip(label: skill),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _ProviderRow(
                      icon: Icons.source_outlined,
                      label: 'Listed by',
                      value: job.provider,
                    ),
                    const Divider(height: 24),
                    if (job.applyUrl != null)
                      _LinkRow(
                        icon: Icons.link_outlined,
                        label: 'Application link',
                        url: job.applyUrl!,
                        onTap: () => _openApplyUrl(context, job.applyUrl!),
                      )
                    else
                      const _ProviderRow(
                        icon: Icons.link_outlined,
                        label: 'Application link',
                        value: 'Available with real listings in Phase 4',
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () =>
                  context.go(AppRoutes.jobMatch(base, job.id)),
              icon: const Icon(Icons.psychology_outlined),
              label: const Text('Why this job matches you'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: PrimaryButton(
            label: alreadyTracked ? 'Tracked — View Applications' : 'Apply Now',
            icon: alreadyTracked ? Icons.track_changes_outlined : Icons.send,
            onPressed: () {
              if (alreadyTracked) {
                context.go('/applications');
                return;
              }
              ref
                  .read(applicationsProvider.notifier)
                  .addAsReadyToApply(job.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Added to your tracker as "Ready to Apply". Real '
                    'submission happens only in Phase 6, through '
                    'authorized integrations.',
                  ),
                  duration: Duration(seconds: 4),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Chip(
      avatar: Icon(icon, size: 16, color: theme.colorScheme.primary),
      label: Text(label),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.url,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              InkWell(
                onTap: onTap,
                child: Text(
                  url,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(value, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
