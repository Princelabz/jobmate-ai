import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/primary_button.dart';
import '../../core/widgets/skill_chip.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/onboarding_skipped_provider.dart';
import '../../data/services/auth_service.dart';

/// Profile setup: collects name, headline, phone, education, experience,
/// skills, roles, locations, salary expectations, work mode and
/// employment type.
///
/// Edit mode is detected from the current profile (non-empty education
/// or skills) and prefills every field from it; saving returns to
/// `/profile`. Onboarding mode starts empty so validation is meaningful
/// and saving continues to `/resume-upload`. Signed-out users are sent
/// back to `/login` instead of getting a blank profile.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _headlineController = TextEditingController();
  final _phoneController = TextEditingController();
  final _educationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _salaryController = TextEditingController();

  static const _skillOptions = [
    'Python',
    'SQL',
    'Pandas',
    'Power BI',
    'Excel',
    'Java',
    'Flutter',
    'Dart',
    'JavaScript',
    'Machine Learning',
    'Communication',
    'Data Visualisation',
  ];
  static const _roleOptions = [
    'Data Analyst',
    'Business Analyst',
    'Data Science Intern',
    'Software Engineer',
    'Flutter Developer',
    'Product Analyst',
    'QA Engineer',
  ];
  static const _locationOptions = [
    'Bengaluru',
    'Mumbai',
    'Delhi NCR',
    'Pune',
    'Hyderabad',
    'Chennai',
    'Remote',
    'Singapore',
  ];
  static const _workModes = ['Remote', 'Hybrid', 'Onsite'];
  static const _employmentTypes = [
    'Full-time',
    'Part-time',
    'Internship',
    'Contract',
  ];

  final Set<String> _skills = {};
  final Set<String> _roles = {};
  final Set<String> _locations = {};
  String _workMode = 'Hybrid';
  String _employmentType = 'Full-time';
  String? _formError;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(authProvider);
    if (current == null) {
      // Signed out: show an error and send the user to sign in instead
      // of creating a blank profile.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to set up your profile.'),
          ),
        );
        context.go('/login');
      });
      return;
    }
    _isEditMode =
        current.education.isNotEmpty || current.skills.isNotEmpty;
    if (_isEditMode) {
      _nameController.text = current.name;
      _headlineController.text = current.headline ?? '';
      _phoneController.text = current.phone ?? '';
      _educationController.text = current.education;
      _experienceController.text = current.experienceYears.toString();
      _salaryController.text = current.salaryExpectationLpa > 0
          ? _trimNumber(current.salaryExpectationLpa)
          : '';
      _skills.addAll(current.skills);
      _roles.addAll(current.preferredRoles);
      _locations.addAll(current.preferredLocations);
      if (_workModes.contains(current.workMode)) {
        _workMode = current.workMode;
      }
      if (_employmentTypes.contains(current.employmentType)) {
        _employmentType = current.employmentType;
      }
    }
  }

  static String _trimNumber(double value) {
    final text = value.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _phoneController.dispose();
    _educationController.dispose();
    _experienceController.dispose();
    _salaryController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;
    if (_skills.isEmpty || _roles.isEmpty || _locations.isEmpty) {
      setState(() => _formError =
          'Pick at least one skill, one preferred role and one '
          'preferred location.');
      return;
    }
    final current = ref.read(authProvider);
    if (current == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to set up your profile.'),
        ),
      );
      context.go('/login');
      return;
    }
    final phone = _phoneController.text.trim();
    final headline = _headlineController.text.trim();
    final updated = current.copyWith(
      name: _nameController.text.trim(),
      phone: phone.isEmpty ? null : phone,
      clearPhone: phone.isEmpty,
      headline: headline.isEmpty ? null : headline,
      clearHeadline: headline.isEmpty,
      education: _educationController.text.trim(),
      experienceYears: int.tryParse(_experienceController.text) ?? 0,
      skills: _skills.toList(),
      preferredRoles: _roles.toList(),
      preferredLocations: _locations.toList(),
      salaryExpectationLpa:
          double.tryParse(_salaryController.text) ?? 0,
      workMode: _workMode,
      employmentType: _employmentType,
    );
    try {
      await ref.read(authProvider.notifier).updateProfile(updated);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
      return;
    }
    if (!mounted) return;
    if (_isEditMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
      context.go('/profile');
    } else {
      context.go('/resume-upload');
    }
  }

  void _skip() {
    ref.read(onboardingSkippedProvider.notifier).markSkipped();
    context.go('/resume-upload');
  }

  Widget _chipSection(
    String title,
    List<String> options,
    Set<String> selected,
    void Function(String) onToggle,
  ) {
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              SkillChip(
                label: option,
                selected: selected.contains(option),
                onTap: () => setState(() => onToggle(option)),
              ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit your profile' : 'Set up your profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tell us about yourself so JOBMATE AI can match you with '
                'the right jobs.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Full name is required'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _headlineController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Headline (e.g. Aspiring Data Analyst)',
                  prefixIcon: Icon(Icons.short_text_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _educationController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Education (e.g. B.Sc. Data Science)',
                  prefixIcon: Icon(Icons.school_outlined),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Education is required'
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _experienceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Experience (years)',
                        hintText: '0',
                        prefixIcon: Icon(Icons.work_outline),
                      ),
                      validator: (v) {
                        final years = int.tryParse(v ?? '');
                        if (years == null || years < 0) {
                          return 'Enter 0 or more';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _salaryController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Expected salary (₹ LPA)',
                        hintText: 'e.g. 5',
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                      validator: (v) {
                        final salary = double.tryParse(v ?? '');
                        if (salary == null || salary <= 0) {
                          return 'Enter a salary';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _chipSection('Your skills', _skillOptions, _skills, (s) {
                if (_skills.contains(s)) {
                  _skills.remove(s);
                } else {
                  _skills.add(s);
                }
              }),
              _chipSection(
                  'Preferred roles', _roleOptions, _roles, (s) {
                if (_roles.contains(s)) {
                  _roles.remove(s);
                } else {
                  _roles.add(s);
                }
              }),
              _chipSection(
                  'Preferred locations', _locationOptions, _locations, (s) {
                if (_locations.contains(s)) {
                  _locations.remove(s);
                } else {
                  _locations.add(s);
                }
              }),
              Text(
                'Work mode',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final mode in _workModes)
                    ButtonSegment(value: mode, label: Text(mode)),
                ],
                selected: {_workMode},
                onSelectionChanged: (s) => setState(
                  () => _workMode = s.isEmpty ? _workMode : s.first,
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                initialValue: _employmentType,
                decoration: const InputDecoration(
                  labelText: 'Employment type',
                ),
                items: [
                  for (final type in _employmentTypes)
                    DropdownMenuItem(value: type, child: Text(type)),
                ],
                onChanged: (v) =>
                    setState(() => _employmentType = v ?? _employmentType),
              ),
              if (_formError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _formError!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEditMode ? 'Save Profile' : 'Continue',
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              Center(
                child: _isEditMode
                    ? TextButton(
                        onPressed: () => context.go('/profile'),
                        child: const Text('Cancel'),
                      )
                    : TextButton(
                        onPressed: _skip,
                        child: const Text('Skip for now'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
