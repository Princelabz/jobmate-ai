import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/application.dart';
import '../../data/providers/applications_provider.dart';

/// Application history: every application in date order, with status,
/// date, notes and follow-up information. Tapping a card opens the
/// job's details (in the Home tab, which owns the job-details route).
class ApplicationHistoryScreen extends ConsumerWidget {
  const ApplicationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final applications = ref.watch(applicationsProvider);
    final sorted = [...applications]
      ..sort((a, b) => b.appliedDate.compareTo(a.appliedDate));
    final dateFormat = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Application history')),
      body: sorted.isEmpty
          ? EmptyState(
              icon: Icons.history,
              title: 'No applications yet',
              message: 'Your application history will appear here.',
              actionLabel: 'Browse jobs',
              onAction: () => context.go('/search'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sorted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final app = sorted[index];
                final color = AppColors.statusColor(app.status);
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () =>
                        context.go('/home/job/${app.job.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  app.job.title,
                                  style: theme.textTheme.titleSmall
                                      ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  app.status.label,
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${app.job.company} · ${app.job.location}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Applied ${dateFormat.format(app.appliedDate)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (app.followUpDate != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Follow-up ${dateFormat.format(app.followUpDate!)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (app.notes != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              app.notes!,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
