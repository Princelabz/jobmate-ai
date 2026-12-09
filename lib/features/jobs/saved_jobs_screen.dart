import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/job_card.dart';
import '../../core/widgets/sample_data_banner.dart';
import '../../data/providers/saved_jobs_provider.dart';

/// Saved jobs: the jobs the user bookmarked, in match-score order.
class SavedJobsScreen extends ConsumerWidget {
  const SavedJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedJobsListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved jobs')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SampleDataBanner(compact: true),
          ),
          Expanded(
            child: saved.isEmpty
                ? EmptyState(
                    icon: Icons.bookmark_border,
                    title: 'No saved jobs yet',
                    message:
                        'Tap the bookmark on any job to save it here.',
                    actionLabel: 'Browse jobs',
                    onAction: () => context.go('/search'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: saved.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final job = saved[index];
                      return JobCard(
                        job: job,
                        onTap: () => context.go(
                          AppRoutes.jobDetails('/saved', job.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
