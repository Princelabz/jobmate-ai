import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/skill_chip.dart';
import '../../data/models/resume_data.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/services/resume_service.dart';

/// Resume analysis: review and correct the resume data saved by the
/// upload screen.
///
/// Reads [resumeDataProvider] — the real picked file name/size and the
/// skills/education seeded from the user's profile. Direct navigation
/// with no resume shows an empty state instead of sample data. Edits
/// are persisted back to the provider on confirm.
class ResumeAnalysisScreen extends ConsumerStatefulWidget {
  const ResumeAnalysisScreen({super.key});

  @override
  ConsumerState<ResumeAnalysisScreen> createState() =>
      _ResumeAnalysisScreenState();
}

class _ResumeAnalysisScreenState extends ConsumerState<ResumeAnalysisScreen> {
  ResumeData? _resume;
  final _summaryController = TextEditingController();
  final _addSkillController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resume == null) {
      final stored = ref.read(resumeDataProvider);
      if (stored != null) {
        _resume = stored;
        _summaryController.text = stored.summary;
      }
    }
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _addSkillController.dispose();
    super.dispose();
  }

  void _removeSkill(String skill) {
    final resume = _resume;
    if (resume == null) return;
    setState(() {
      _resume = resume.copyWith(
        skills: resume.skills.where((s) => s != skill).toList(),
      );
    });
  }

  void _addSkill() {
    final resume = _resume;
    if (resume == null) return;
    final value = _addSkillController.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a skill first.')),
      );
      return;
    }
    if (resume.skills.any((s) => s.toLowerCase() == value.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That skill is already listed.')),
      );
      return;
    }
    setState(() {
      _resume = resume.copyWith(skills: [...resume.skills, value]);
      _addSkillController.clear();
    });
  }

  void _confirm() {
    final resume = _resume;
    if (resume == null || resume.skills.isEmpty) return;
    ref.read(resumeDataProvider.notifier).save(resume);
    ref.read(authProvider.notifier).setResumeFileName(resume.fileName);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Resume saved.')),
    );
    context.go('/home');
  }

  Widget _listSection(String title, List<String> items, IconData icon) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final item in items)
                ListTile(
                  leading: Icon(icon, size: 20),
                  title: Text(item, style: theme.textTheme.bodyMedium),
                  dense: true,
                ),
              if (items.isEmpty)
                ListTile(
                  leading: Icon(icon, size: 20),
                  title: Text(
                    'Nothing listed yet.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  dense: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stored = ref.watch(resumeDataProvider);
    if (stored == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Resume analysis')),
        body: EmptyState(
          icon: Icons.upload_file_outlined,
          title: 'No resume uploaded yet',
          message:
              'Upload your resume first so we can review it with you.',
          actionLabel: 'Upload a resume',
          onAction: () => context.go('/resume-upload'),
        ),
      );
    }
    // Seed the editable copy from the stored data the first time it is
    // available (e.g. after navigating here from the upload screen).
    final resume = _resume ?? stored;
    if (_resume == null) {
      _resume = stored;
      _summaryController.text = stored.summary;
    }
    final sizeLabel = resume.fileSizeKb != null
        ? ' (${resume.fileSizeKb} KB)'
        : '';
    return Scaffold(
      appBar: AppBar(title: const Text('Resume analysis')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Parsed ${resume.fileName}$sizeLabel. Review and '
                        'correct anything below — nothing is invented '
                        'for you.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Professional summary',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _summaryController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Your professional summary',
              ),
              onChanged: (v) => setState(
                () => _resume = resume.copyWith(summary: v),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Skills (${resume.skills.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in resume.skills)
                  SkillChip(
                    label: skill,
                    onDeleted: () => _removeSkill(skill),
                  ),
              ],
            ),
            if (resume.skills.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Add at least one skill.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addSkillController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addSkill(),
                    decoration: const InputDecoration(
                      hintText: 'Add a skill',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSkill,
                  icon: const Icon(Icons.add),
                  tooltip: 'Add skill',
                ),
              ],
            ),
            const SizedBox(height: 20),
            _listSection(
                'Education', resume.education, Icons.school_outlined),
            _listSection(
                'Experience', resume.experience, Icons.work_outline),
            _listSection(
                'Projects', resume.projects, Icons.folder_outlined),
            _listSection('Certifications', resume.certifications,
                Icons.verified_outlined),
            _listSection(
                'Tools', resume.tools, Icons.build_outlined),
            PrimaryButton(
              label: 'Confirm & Continue',
              onPressed: resume.skills.isEmpty ? null : _confirm,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
