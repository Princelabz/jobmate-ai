import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/job_card.dart';
import '../../core/widgets/sample_data_banner.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/application.dart';
import '../../data/models/job.dart';
import '../../data/providers/applications_provider.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/filters_provider.dart';
import '../../data/providers/jobs_provider.dart';
import '../../data/providers/notifications_provider.dart';
import '../../data/providers/tracker_filter_provider.dart';
import '../../data/services/match_service.dart';

/// Home dashboard: greeting, search entry, top matches, AI assistant
/// entry and the job feed.
///
/// Home uses the raw job list ([jobsProvider]), never the shared
/// [filteredJobsProvider], so Search filters can never empty it.
/// "Top matches" is the 3 highest computed match scores; "Fresh
/// listings" is the rest, newest first — so every job is reachable.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _seeAll(BuildContext context, WidgetRef ref) {
    ref.read(filtersProvider.notifier).clear();
    context.go('/search');
  }

  void _goToTracker(
    BuildContext context,
    WidgetRef ref,
    ApplicationStatus? status,
  ) {
    ref.read(trackerFilterProvider.notifier).state = status;
    context.go('/applications');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider);
    final jobs = ref.watch(jobsProvider);
    final applications = ref.watch(applicationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final firstName = (user?.name ?? 'there').split(' ').first;

    // Top matches: highest computed match score first (falls back to the
    // sample score when the profile has no skills).
    final byMatch = List<Job>.from(jobs)
      ..sort(
        (a, b) => ref
            .watch(jobMatchProvider(b.id))
            .score
            .compareTo(ref.watch(jobMatchProvider(a.id)).score),
      );
    final topMatches = byMatch.take(3).toList();
    final topMatchIds = topMatches.map((job) => job.id).toSet();
    // Fresh listings: everything else, newest first.
    final freshListings = jobs
        .where((job) => !topMatchIds.contains(job.id))
        .toList()
      ..sort((a, b) => a.postedDaysAgo.compareTo(b.postedDaysAgo));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi, $firstName 👋',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Let’s find your next role',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: () => context.go('/home/notifications'),
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Notifications',
              ),
              if (unread > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SampleDataBanner(),
          const SizedBox(height: 16),
          // Search entry
          InkWell(
            onTap: () => context.go('/search'),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Search jobs, companies, skills…',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Stats row
          Row(
            children: [
              _StatCard(
                label: 'Applications',
                value: '${applications.length}',
                icon: Icons.track_changes_outlined,
                onTap: () => _goToTracker(context, ref, null),
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Interviews',
                value:
                    '${applications.where((a) => a.status == ApplicationStatus.interview).length}',
                icon: Icons.event_outlined,
                onTap: () =>
                    _goToTracker(context, ref, ApplicationStatus.interview),
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Offers',
                value:
                    '${applications.where((a) => a.status == ApplicationStatus.offer).length}',
                icon: Icons.celebration_outlined,
                onTap: () =>
                    _goToTracker(context, ref, ApplicationStatus.offer),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // AI assistant entry
          Card(
            color: theme.colorScheme.primaryContainer,
            child: InkWell(
              onTap: () => context.go('/home/assistant'),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.psychology_outlined,
                      size: 32,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Career Assistant',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Career advice, cover letters, interview prep',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (jobs.isEmpty)
            EmptyState(
              icon: Icons.work_outline,
              title: 'No jobs yet',
              message: 'Check back soon — new listings will show up here.',
              actionLabel: 'Browse jobs',
              onAction: () => _seeAll(context, ref),
            )
          else ...[
            SectionHeader(
              title: 'Top matches for you',
              actionLabel: 'See all',
              onActionTap: () => _seeAll(context, ref),
            ),
            const SizedBox(height: 12),
            for (final Job job in topMatches) ...[
              JobCard(
                job: job,
                onTap: () => context.go(
                  AppRoutes.jobDetails('/home', job.id),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SectionHeader(
              title: 'Fresh listings',
              actionLabel: 'See all',
              onActionTap: () => _seeAll(context, ref),
            ),
            const SizedBox(height: 12),
            for (final Job job in freshListings) ...[
              JobCard(
                job: job,
                onTap: () => context.go(
                  AppRoutes.jobDetails('/home', job.id),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
