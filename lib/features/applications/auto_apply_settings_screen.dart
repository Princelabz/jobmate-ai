import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/providers/auto_apply_provider.dart';

/// Auto-apply settings.
///
/// Every control reads/writes [autoApplyProvider] immediately, so the
/// rules persist on this device the moment they change. Nothing is
/// submitted from here: the automated application engine is Phase 6
/// and only ever submits through authorized integrations, with the
/// user's approval settings respected. That is stated on the screen,
/// not hidden.
class AutoApplySettingsScreen extends ConsumerWidget {
  const AutoApplySettingsScreen({super.key});

  static const _approvalModes = [
    'Ask before each application',
    'Auto-apply approved matches only',
  ];
  static const _roleOptions = [
    'Data Analyst',
    'Business Analyst',
    'Data Science Intern',
    'Software Engineer',
  ];
  static const _locationOptions = [
    'Bengaluru',
    'Mumbai',
    'Delhi NCR',
    'Remote',
  ];

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rules = ref.watch(autoApplyProvider);
    final notifier = ref.read(autoApplyProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Auto-apply settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rules are saved on this device. The auto-apply engine '
              'arrives in Phase 6 — nothing is submitted from here.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: theme.colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppConstants.autoApplyPhaseNote,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable auto-apply'),
              subtitle: const Text(
                'JOBMATE AI applies only to jobs that pass your rules.',
              ),
              value: rules.enabled,
              onChanged: (v) {
                notifier.setEnabled(v);
                _snack(
                  context,
                  'Auto-apply rules updated — saved on this device.',
                );
              },
            ),
            const Divider(),
            ListTile(
              title: const Text('Minimum match score'),
              subtitle: Text(
                'Only apply to jobs scoring ${rules.minScore}% or more.',
              ),
              trailing: Text(
                '${rules.minScore}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Slider(
              value: rules.minScore.toDouble(),
              min: 50,
              max: 100,
              divisions: 10,
              label: '${rules.minScore}%',
              onChanged: (v) => notifier.setMinScore(v.toInt()),
            ),
            ListTile(
              title: const Text('Maximum applications per day'),
              trailing: Text(
                '${rules.maxDaily}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Slider(
              value: rules.maxDaily.toDouble(),
              min: 1,
              max: 25,
              divisions: 24,
              label: '${rules.maxDaily}',
              onChanged: (v) => notifier.setMaxDaily(v.toInt()),
            ),
            ListTile(
              title: const Text('Minimum salary'),
              trailing: Text(
                '₹${rules.minSalaryLpa} LPA',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Slider(
              value: rules.minSalaryLpa.toDouble(),
              min: 0,
              max: 20,
              divisions: 20,
              label: '₹${rules.minSalaryLpa} LPA',
              onChanged: (v) => notifier.setMinSalary(v.toInt()),
            ),
            const SizedBox(height: 8),
            Text(
              'Preferred roles',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in _roleOptions)
                  FilterChip(
                    label: Text(role),
                    selected: rules.roles.contains(role),
                    onSelected: (_) => notifier.toggleRole(role),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Preferred locations',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final location in _locationOptions)
                  FilterChip(
                    label: Text(location),
                    selected: rules.locations.contains(location),
                    onSelected: (_) => notifier.toggleLocation(location),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _approvalModes.contains(rules.approvalMode)
                  ? rules.approvalMode
                  : _approvalModes.first,
              decoration: const InputDecoration(
                labelText: 'Application approval',
              ),
              items: [
                for (final mode in _approvalModes)
                  DropdownMenuItem(value: mode, child: Text(mode)),
              ],
              onChanged: (v) {
                if (v == null) return;
                notifier.setApprovalMode(v);
                _snack(context, 'Approval mode: $v');
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Safety rules (always on): never bypass CAPTCHA or platform '
              'restrictions, never store external account passwords, and '
              'never report an application as submitted without '
              'confirmation. If a platform does not permit automated '
              'submission, JOBMATE AI prepares the application and opens '
              'the official application page instead.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
