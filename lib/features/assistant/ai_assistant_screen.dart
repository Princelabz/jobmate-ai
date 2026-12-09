import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/job.dart';
import '../../data/providers/applications_provider.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/jobs_provider.dart';
import '../../data/providers/saved_jobs_provider.dart';
import '../../data/services/local_store.dart';
import '../../data/services/match_service.dart';

/// AI Career Assistant.
///
/// Replies are grounded in REAL data on this device — the signed-in
/// profile, saved jobs and computed match scores — never invented
/// specifics. Clearly labelled as an on-device preview; live
/// OpenAI-backed assistance arrives in Phase 5. Chat history is
/// persisted locally (cap 50 messages) and restored on open.
class AIAssistantScreen extends ConsumerStatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  ConsumerState<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _ChatMessage {
  _ChatMessage({required this.text, required this.isUser});
  final String text;
  final bool isUser;

  Map<String, dynamic> toJson() => {
        'role': isUser ? 'user' : 'assistant',
        'text': text,
      };

  factory _ChatMessage.fromJson(Map<String, dynamic> json) {
    return _ChatMessage(
      text: json['text'] as String? ?? '',
      isUser: json['role'] == 'user',
    );
  }
}

const _greetingText = 'Hi! I’m your AI career assistant (preview). Ask me '
    'about cover letters, interview prep, resume tips, skill gaps or '
    'career paths.';

const _previewLabel =
    '\n\n(On-device preview — computed from your profile and saved jobs '
    'on this device.)';

class _AIAssistantScreenState extends ConsumerState<AIAssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    final stored = ref
        .read(localStoreProvider)
        .getJsonList(StoreKeys.assistantHistory);
    final restored = [
      for (final json in stored) _ChatMessage.fromJson(json),
    ].where((m) => m.text.isNotEmpty).toList();
    if (restored.isEmpty) {
      _messages.add(_ChatMessage(text: _greetingText, isUser: false));
    } else {
      _messages.addAll(restored);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _persist() {
    final history = _messages.length > 50
        ? _messages.sublist(_messages.length - 50)
        : _messages;
    unawaited(
      ref.read(localStoreProvider).setJsonList(
            StoreKeys.assistantHistory,
            [for (final m in history) m.toJson()],
          ),
    );
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  /// The saved or applied job with the highest computed match score,
  /// or null when there is no job to talk about.
  Job? _topJob() {
    final saved = ref.read(savedJobsListProvider);
    final appliedJobs =
        ref.read(applicationsProvider).map((a) => a.job).toList();
    final candidates = saved.isNotEmpty ? saved : appliedJobs;
    if (candidates.isEmpty) return null;
    Job? best;
    var bestScore = -1;
    for (final job in candidates) {
      final score = ref.read(jobMatchProvider(job.id)).score;
      if (score > bestScore) {
        bestScore = score;
        best = job;
      }
    }
    return best;
  }

  String _skillGapReply() {
    final saved = ref.read(savedJobsListProvider);
    if (saved.isEmpty) {
      return 'Save some jobs first and I’ll compare their required '
          'skills with yours.$_previewLabel';
    }
    final profile = ref.read(authProvider);
    final profileSkills = {
      for (final s in profile?.skills ?? []) s.toLowerCase(),
    };
    final missingCounts = <String, int>{};
    final presentCounts = <String, int>{};
    for (final job in saved) {
      for (final skill in job.skills) {
        if (profileSkills.contains(skill.toLowerCase())) {
          presentCounts[skill] = (presentCounts[skill] ?? 0) + 1;
        } else {
          missingCounts[skill] = (missingCounts[skill] ?? 0) + 1;
        }
      }
    }
    final total = saved.length;
    final lines = <String>['Your skill gaps vs your $total saved '
        'job${total == 1 ? '' : 's'}:'];
    final missing = missingCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (missing.isEmpty) {
      lines.add('You already list every skill your saved jobs ask for.');
    } else {
      for (final entry in missing) {
        lines.add('• ${entry.key} — appears in ${entry.value} of your '
            '$total saved jobs and isn’t in your skills yet.');
      }
    }
    final present = presentCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final entry in present) {
      lines.add('• ${entry.key} — appears in ${entry.value} of your '
          '$total saved jobs and is already in your skills.');
    }
    return '${lines.join('\n')}$_previewLabel';
  }

  String _coverLetterReply() {
    final job = _topJob();
    if (job == null) {
      return 'You have no saved or applied jobs yet, so I have nothing '
          'to tailor a letter to. Save a job you like and ask me again '
          '— or ask me to find jobs for you.$_previewLabel';
    }
    final profile = ref.read(authProvider);
    final name = profile?.name.isNotEmpty == true ? profile!.name : 'I';
    final match = ref.read(jobMatchProvider(job.id));
    final skills = match.matchingSkills.isNotEmpty
        ? match.matchingSkills.take(3).join(', ')
        : job.skills.take(3).join(', ');
    final score = match.score;
    return 'Here is a cover-letter draft for the ${job.title} role at '
        '${job.company} (your match: $score%):\n\n'
        'Dear Hiring Manager,\n\n'
        '$name, and I am applying for the ${job.title} position at '
        '${job.company}. My experience with $skills lines up directly '
        'with what this role asks for.\n\n'
        'In my recent work I have used these skills on real data '
        'projects, and I am keen to bring that same hands-on approach '
        'to your team.\n\n'
        'Thank you for considering my application — I would welcome '
        'the chance to discuss the role in an interview.\n\n'
        'Kind regards,\n${profile?.name ?? ''}$_previewLabel';
  }

  String _interviewReply() {
    final job = _topJob();
    if (job == null) {
      return 'Save a job first and I’ll build interview questions from '
          'its required skills.$_previewLabel';
    }
    final skills = job.skills.take(3).toList();
    if (skills.isEmpty) {
      return 'The ${job.title} role at ${job.company} lists no required '
          'skills, so I can’t build skill questions for it yet.'
          '$_previewLabel';
    }
    final lines = <String>[
      'Interview prep for ${job.title} at ${job.company}:',
    ];
    for (final skill in skills) {
      lines.add('• "Explain $skill and describe a time you used it in '
          'a project."');
    }
    lines.add('• "Tell me about yourself" — 60 seconds: background, '
        'one project, why this role.');
    return '${lines.join('\n')}$_previewLabel';
  }

  String _resumeReply() {
    final profile = ref.read(authProvider);
    if (profile == null) {
      return 'I can’t see a profile yet — sign in and complete your '
          'profile and I’ll report its completion here.$_previewLabel';
    }
    final completion = profile.completionPercent;
    final missing = <String>[];
    if (profile.phone == null || profile.phone!.isEmpty) {
      missing.add('phone number');
    }
    if (profile.headline == null || profile.headline!.isEmpty) {
      missing.add('headline');
    }
    if (profile.education.isEmpty) missing.add('education');
    if (profile.skills.isEmpty) missing.add('skills');
    if (profile.preferredRoles.isEmpty) missing.add('preferred roles');
    if (profile.preferredLocations.isEmpty) {
      missing.add('preferred locations');
    }
    if (profile.experienceYears <= 0) missing.add('experience');
    if (profile.salaryExpectationLpa <= 0) {
      missing.add('salary expectation');
    }
    if (profile.resumeFileName == null ||
        profile.resumeFileName!.isEmpty) {
      missing.add('resume upload');
    }
    final buffer = StringBuffer(
      'Your profile is $completion% complete.',
    );
    if (missing.isEmpty) {
      buffer.write(' Nothing is missing — well done.');
    } else {
      buffer.write('\n\nStill missing: ${missing.join(', ')}.');
    }
    buffer.write('\n\nResume tips:\n'
        '• Lead with skills and projects, not an objective.\n'
        '• Quantify results where you can.\n'
        '• Match keywords from the job description — the match engine '
        'reads the same words.');
    return '$buffer$_previewLabel';
  }

  String _jobRecommendReply() {
    final jobs = ref.read(jobsProvider);
    if (jobs.isEmpty) {
      return 'No jobs are available to recommend right now.'
          '$_previewLabel';
    }
    final scored = [
      for (final job in jobs)
        (job: job, score: ref.read(jobMatchProvider(job.id)).score),
    ]..sort((a, b) => b.score.compareTo(a.score));
    final top = scored.take(3).toList();
    final lines = <String>['Top matches for you, by computed match score:'];
    for (var i = 0; i < top.length; i++) {
      final entry = top[i];
      lines.add('${i + 1}. ${entry.job.title} at ${entry.job.company} '
          '— ${entry.score}% match (${entry.job.location}).');
    }
    return '${lines.join('\n')}$_previewLabel';
  }

  String _groundedReply(String input) {
    final text = input.toLowerCase();
    if (text.contains('cover letter')) return _coverLetterReply();
    if (text.contains('interview')) return _interviewReply();
    if (text.contains('skill gap') || text.contains('gap')) {
      return _skillGapReply();
    }
    if (text.contains('resume')) return _resumeReply();
    if (text.contains('job') ||
        text.contains('find') ||
        text.contains('recommend')) {
      return _jobRecommendReply();
    }
    if (text.contains('career') || text.contains('roadmap')) {
      final profile = ref.read(authProvider);
      final roles = profile?.preferredRoles ?? const [];
      final skills = profile?.skills ?? const [];
      final buffer = StringBuffer(
        'A realistic next step for you:\n\n',
      );
      if (roles.isNotEmpty) {
        buffer.write(
          '• Aim first at ${roles.join(', ')} roles — those are the '
          'roles you listed.\n',
        );
      }
      buffer.write(
        '• You currently list ${skills.length} skill'
        '${skills.length == 1 ? '' : 's'}'
        '${skills.isEmpty ? '' : ' (${skills.take(3).join(', ')})'}.\n'
        '• Close the gaps I can measure: ask me for your skill gaps '
        'against your saved jobs, then add the missing skill to your '
        'profile once you have practised it.',
      );
      return '$buffer$_previewLabel';
    }
    if (RegExp(r'\b(hello|hi|hey)\b').hasMatch(text)) {
      return 'Hello! I can write a cover letter for your best-matching '
          'job, prep interview questions from a job’s required skills, '
          'compare your skills against your saved jobs, recommend jobs '
          'by match score, or report your profile completion.'
          '$_previewLabel';
    }
    return 'I can help with:\n'
        '• Cover letters — tailored to your best-matching saved job.\n'
        '• Interview prep — questions built from a job’s required skills.\n'
        '• Skill gaps — your saved jobs’ required skills vs yours.\n'
        '• Job recommendations — your top matches by computed score.\n'
        '• Resume/profile — your real completion percentage and what’s '
        'missing.\n\n'
        'Try one of the suggestions below.$_previewLabel';
  }

  void _sendPrompt(String prompt) {
    final text = prompt.trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _typing = true;
    });
    _persist();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final reply = _groundedReply(text);
      setState(() {
        _messages.add(_ChatMessage(text: reply, isUser: false));
        _typing = false;
      });
      _persist();
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    });
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    _sendPrompt(text);
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _typing = false;
    });
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final itemCount = _messages.length + (_typing ? 1 : 0);
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Career Assistant'),
        actions: [
          IconButton(
            onPressed: _clearChat,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear chat',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: theme.colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Icon(Icons.info_outline,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppConstants.assistantPreviewNote,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: itemCount,
              itemBuilder: (context, index) {
                if (_typing && index == _messages.length) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'JOBMATE is typing…',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  );
                }
                final message = _messages[index];
                final alignment = message.isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start;
                return Column(
                  crossAxisAlignment: alignment,
                  children: [
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: message.isUser
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        message.text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: message.isUser
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (label, prompt) in [
                    ('Skill gaps', 'What are my skill gaps?'),
                    ('Cover letter', 'Write me a cover letter'),
                    ('Interview prep', 'Interview prep'),
                    ('Find jobs', 'Find jobs for me'),
                  ]) ...[
                    ActionChip(
                      label: Text(label),
                      onPressed: () => _sendPrompt(prompt),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask about jobs, resumes, interviews…',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
