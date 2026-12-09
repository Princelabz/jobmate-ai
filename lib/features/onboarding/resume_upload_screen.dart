import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/primary_button.dart';
import '../../data/models/resume_data.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/onboarding_skipped_provider.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/resume_service.dart';

/// Resume upload: picks a real PDF/DOCX file (max 5 MB) from the device
/// via [pickResume] and uploads it to the private Supabase `resumes`
/// bucket, recording it in the `resumes` table (see
/// [ResumeRepository]). A failed upload blocks the flow with a clear
/// error — the file is never silently kept only on this device.
class ResumeUploadScreen extends ConsumerStatefulWidget {
  const ResumeUploadScreen({super.key});

  @override
  ConsumerState<ResumeUploadScreen> createState() => _ResumeUploadScreenState();
}

class _ResumeUploadScreenState extends ConsumerState<ResumeUploadScreen> {
  PickedResume? _picked;
  bool _isLoading = false;

  Future<void> _pick() async {
    try {
      final picked = await pickResume();
      if (picked == null) return; // User cancelled the picker.
      if (!mounted) return;
      setState(() => _picked = picked);
    } on ResumePickFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _analyse() async {
    final picked = _picked;
    if (picked == null) return;
    final profile = ref.read(authProvider);
    final userId = ref.read(authProvider.notifier).currentUserId;
    if (userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to upload your resume.'),
        ),
      );
      context.go('/login');
      return;
    }
    setState(() => _isLoading = true);
    // Upload first: a failed upload blocks the flow with a clear
    // error instead of pretending the file is stored.
    try {
      final bytes = await readPickedBytes(picked);
      if (bytes == null) {
        throw const AuthFailure('Could not read the selected file.');
      }
      await ref.read(resumeRepositoryProvider).upload(
            resume: PickedResume(
              fileName: picked.fileName,
              sizeBytes: picked.sizeBytes,
              path: picked.path,
              bytes: bytes,
            ),
            userId: userId,
          );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }
    ref.read(authProvider.notifier).setResumeFileName(picked.fileName);
    ref.read(resumeDataProvider.notifier).save(
          ResumeData(
            fileName: picked.fileName,
            fileSizeKb: (picked.sizeBytes / 1024).round(),
            summary: '',
            skills: profile?.skills ?? const [],
            education: profile != null && profile.education.isNotEmpty
                ? [profile.education]
                : const [],
            experience: const [],
            projects: const [],
            certifications: const [],
            tools: const [],
          ),
        );
    if (!mounted) return;
    setState(() => _isLoading = false);
    context.go('/resume-analysis');
  }

  void _skip() {
    ref.read(onboardingSkippedProvider.notifier).markSkipped();
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Upload your resume')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your resume powers everything — match scores, skill gaps '
              'and tailored cover letters.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      _picked == null
                          ? Icons.upload_file_outlined
                          : Icons.description_outlined,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _picked?.fileName ?? 'No file selected',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _picked != null
                          ? _picked!.sizeLabel
                          : 'PDF or DOCX, up to 5 MB',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_picked != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() => _picked = null),
                        child: const Text('Remove'),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pick,
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Pick PDF'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pick,
                            icon: const Icon(Icons.description_outlined),
                            label: const Text('Pick DOCX'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your file is stored securely in your account '
                        '(private storage, only you can open it). AI '
                        'parsing of the file contents arrives in Phase 3.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Analyse My Resume',
              isLoading: _isLoading,
              onPressed: _picked == null ? null : _analyse,
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _skip,
                child: const Text('Skip for now'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
