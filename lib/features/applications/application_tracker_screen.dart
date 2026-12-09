import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/application.dart';
import '../../data/providers/applications_provider.dart';
import '../../data/providers/tracker_filter_provider.dart';

/// Application tracker: the pipeline across all nine statuses.
///
/// Filter chips read/write [trackerFilterProvider] (the single source of
/// truth — Home/Profile stat cards set it before navigating here).
/// Tapping an application opens a sheet where its status, notes and
/// follow-up date can be changed, and where it can be withdrawn or
/// removed.
class ApplicationTrackerScreen extends ConsumerWidget {
  const ApplicationTrackerScreen({super.key});

  void _showDetails(BuildContext context, WidgetRef ref,
      ApplicationItem application) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('d MMM yyyy');
    final notesController =
        TextEditingController(text: application.notes ?? '');
    var followUpDate = application.followUpDate;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: 24 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      application.job.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${application.job.company} · ${application.job.location}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (application.applicationLink != null) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final uri = Uri.tryParse(
                            application.applicationLink!,
                          );
                          var opened = false;
                          if (uri != null) {
                            try {
                              opened = await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {
                              opened = false;
                            }
                          }
                          if (!opened && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not open the application link.',
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(
                          application.applicationLink!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Notes',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Add a note about this application…',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          final saved = ref
                              .read(applicationsProvider.notifier)
                              .updateNotes(
                                application.id,
                                notesController.text.trim(),
                              );
                          if (saved && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Note saved.'),
                              ),
                            );
                          }
                        },
                        child: const Text('Save note'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Follow-up',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            followUpDate == null
                                ? 'No follow-up date set.'
                                : 'Follow-up on ${dateFormat.format(followUpDate!)}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: sheetContext,
                              initialDate: followUpDate ??
                                  DateTime.now().add(
                                    const Duration(days: 7),
                                  ),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (picked == null) return;
                            final saved = ref
                                .read(applicationsProvider.notifier)
                                .setFollowUpDate(application.id, picked);
                            if (saved) {
                              setSheetState(() => followUpDate = picked);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Follow-up set for '
                                      '${dateFormat.format(picked)}.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Set follow-up'),
                        ),
                        if (followUpDate != null)
                          TextButton(
                            onPressed: () {
                              final cleared = ref
                                  .read(applicationsProvider.notifier)
                                  .clearFollowUpDate(application.id);
                              if (cleared) {
                                setSheetState(() => followUpDate = null);
                              }
                            },
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Update status',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final status in ApplicationStatus.values)
                          ChoiceChip(
                            label: Text(status.label),
                            selected: application.status == status,
                            onSelected: (_) {
                              ref
                                  .read(applicationsProvider.notifier)
                                  .updateStatus(application.id, status);
                              Navigator.of(sheetContext).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Status updated to ${status.label}.',
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final withdrawn = ref
                                  .read(applicationsProvider.notifier)
                                  .withdraw(application.id);
                              Navigator.of(sheetContext).pop();
                              if (withdrawn && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Application withdrawn.'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.undo_outlined),
                            label: const Text('Withdraw application'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  theme.colorScheme.error,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: sheetContext,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Remove application?'),
                                content: const Text(
                                  'Remove this application from your '
                                  'tracker?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(
                                      dialogContext,
                                    ).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(
                                      dialogContext,
                                    ).pop(true),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            final removed = ref
                                .read(applicationsProvider.notifier)
                                .remove(application.id);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                            if (removed && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Application removed.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Remove'),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(notesController.dispose);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(trackerFilterProvider);
    final applications = ref.watch(applicationsByStatusProvider(filter));
    final all = ref.watch(applicationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Applications'),
        actions: [
          IconButton(
            onPressed: () => context.go('/applications/auto-apply'),
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'Auto-apply settings',
          ),
          IconButton(
            onPressed: () => context.go('/applications/history'),
            icon: const Icon(Icons.history),
            tooltip: 'Application history',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(
                  label: Text('All (${all.length})'),
                  selected: filter == null,
                  onSelected: (_) =>
                      ref.read(trackerFilterProvider.notifier).state = null,
                ),
                const SizedBox(width: 8),
                for (final status in ApplicationStatus.values) ...[
                  ChoiceChip(
                    label: Text(
                      '${status.label} (${all.where((a) => a.status == status).length})',
                    ),
                    selected: filter == status,
                    onSelected: (_) => ref
                        .read(trackerFilterProvider.notifier)
                        .state = status,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: applications.isEmpty
                ? EmptyState(
                    icon: Icons.track_changes_outlined,
                    title: 'No applications here',
                    message: filter == null
                        ? 'Apply to a job to start tracking it.'
                        : 'No applications with status '
                            '"${filter.label}" yet.',
                    actionLabel: 'Browse jobs',
                    onAction: () => context.go('/search'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: applications.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final app = applications[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _showDetails(context, ref, app),
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.statusColor(app.status)
                                    .withValues(alpha: 0.15),
                            child: Icon(
                              Icons.work_outline,
                              color: AppColors.statusColor(
                                app.status,
                              ),
                            ),
                          ),
                          title: Text(
                            app.job.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${app.job.company} · ${app.job.location}',
                          ),
                          trailing: _StatusBadge(status: app.status),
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

/// Coloured status badge.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
