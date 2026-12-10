import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/skill_chip.dart';
import '../../data/models/application.dart';
import '../../data/providers/applications_provider.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/saved_jobs_provider.dart';
import '../../data/providers/tracker_filter_provider.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/resume_service.dart';

/// User profile: identity, completion, skills and quick stats.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  /// Opens the uploaded resume in the browser via a short-lived
  /// signed URL (the `resumes` bucket is private).
  Future<void> _viewResume(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(authProvider.notifier).currentUserId;
    if (userId == null) return;
    try {
      final repo = ref.read(resumeRepositoryProvider);
      final record = await repo.latest(userId: userId);
      if (record == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No resume uploaded yet.')),
        );
        return;
      }
      final url = await repo.signedUrl(record);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on AuthFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  /// Deletes the uploaded resume from Storage and the database, then
  /// clears it from the profile. Asks for confirmation first.
  Future<void> _removeResume(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove resume?'),
        content: const Text(
          'This deletes the uploaded resume file from your account. '
          'You can upload a new one any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final userId = ref.read(authProvider.notifier).currentUserId;
    if (userId == null) return;
    try {
      final repo = ref.read(resumeRepositoryProvider);
      final record = await repo.latest(userId: userId);
      if (record != null) await repo.delete(record);
      await ref.read(authProvider.notifier).clearResumeFileName();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resume removed.')),
      );
    } on AuthFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider);
    final savedCount = ref.watch(savedJobsProvider).length;
    final applications = ref.watch(applicationsProvider);
    final name = user?.name ?? 'Guest';
    final completion = user?.completionPercent ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: () => context.go('/profile/settings'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            user?.headline ?? 'Job seeker',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Profile completion',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$completion%',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: completion / 100,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(height: 8),
                    if (user?.resumeFileName == null)
                      Text(
                        'Upload your resume to reach 100%.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      InkWell(
                        onTap: () => _viewResume(context, ref),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Resume uploaded: ${user!.resumeFileName} — tap to view',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.open_in_new,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _StatTile(
                  label: 'Saved',
                  value: '$savedCount',
                  onTap: () => context.go('/saved'),
                ),
                const SizedBox(width: 12),
                _StatTile(
                  label: 'Applied',
                  value: '${applications.length}',
                  onTap: () {
                    ref.read(trackerFilterProvider.notifier).state = null;
                    context.go('/applications');
                  },
                ),
                const SizedBox(width: 12),
                _StatTile(
                  label: 'Interviews',
                  value:
                      '${applications.where((a) => a.status == ApplicationStatus.interview).length}',
                  onTap: () {
                    ref.read(trackerFilterProvider.notifier).state =
                        ApplicationStatus.interview;
                    context.go('/applications');
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Skills',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (user == null || user.skills.isEmpty)
              Text(
                'No skills added yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final skill in user.skills) SkillChip(label: skill),
                ],
              ),
            const SizedBox(height: 20),
            Text(
              'Details',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.school_outlined,
                    label: 'Education',
                    value: user?.education ?? '—',
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.work_outline,
                    label: 'Experience',
                    value: user == null
                        ? '—'
                        : '${user.experienceYears} year${user.experienceYears == 1 ? '' : 's'}',
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.business_center_outlined,
                    label: 'Preferred roles',
                    value: user == null || user.preferredRoles.isEmpty
                        ? '—'
                        : user.preferredRoles.join(', '),
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Preferred locations',
                    value: user == null || user.preferredLocations.isEmpty
                        ? '—'
                        : user.preferredLocations.join(', '),
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.home_work_outlined,
                    label: 'Work mode',
                    value: user?.workMode ?? '—',
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.currency_rupee,
                    label: 'Expected salary',
                    value: user == null || user.salaryExpectationLpa <= 0
                        ? '—'
                        : '₹${user.salaryExpectationLpa.toInt()} LPA',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.go('/profile-setup'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profile'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => context.go('/resume-upload'),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Update Resume'),
            ),
            if (user?.resumeFileName != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _removeResume(context, ref),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove resume'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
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
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
      title: Text(label),
      trailing: Text(
        value,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
