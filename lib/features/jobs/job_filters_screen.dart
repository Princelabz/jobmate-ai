import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/primary_button.dart';
import '../../core/widgets/skill_chip.dart';
import '../../data/providers/filters_provider.dart';

/// Job filters: location, type, mode, minimum salary, minimum match
/// score and sort.
///
/// Draft pattern: chips/sliders/segmented controls mutate only a local
/// draft copied from [filtersProvider] in [initState]. "Show Results"
/// applies the draft to the provider and pops; the AppBar/system back
/// button pops without applying, so edits can be abandoned. "Clear all"
/// resets only the draft's filter fields — the search query is untouched.
class JobFiltersScreen extends ConsumerStatefulWidget {
  const JobFiltersScreen({super.key});

  @override
  ConsumerState<JobFiltersScreen> createState() => _JobFiltersScreenState();
}

class _JobFiltersScreenState extends ConsumerState<JobFiltersScreen> {
  static const _locations = [
    'Bengaluru',
    'Mumbai',
    'Delhi NCR',
    'Pune',
    'Hyderabad',
    'Remote',
    'Singapore',
  ];
  static const _types = ['Full-time', 'Part-time', 'Internship', 'Contract'];
  static const _modes = ['Remote', 'Onsite', 'Hybrid'];

  late Set<String> _draftLocations;
  late Set<String> _draftTypes;
  late Set<String> _draftModes;
  late double _draftMinSalary;
  late int _draftMinMatchScore;
  late JobSort _draftSort;

  @override
  void initState() {
    super.initState();
    final filters = ref.read(filtersProvider);
    _draftLocations = Set<String>.from(filters.locations);
    _draftTypes = Set<String>.from(filters.types);
    _draftModes = Set<String>.from(filters.modes);
    _draftMinSalary = filters.minSalaryLpa;
    _draftMinMatchScore = filters.minMatchScore;
    _draftSort = filters.sortBy;
  }

  void _toggleDraft(Set<String> draft, String value) {
    setState(() {
      if (!draft.add(value)) draft.remove(value);
    });
  }

  /// Resets only the draft's filter fields. The search query lives in the
  /// provider and is deliberately left alone.
  void _clearDraft() {
    setState(() {
      _draftLocations = {};
      _draftTypes = {};
      _draftModes = {};
      _draftMinSalary = 0;
      _draftMinMatchScore = 0;
      _draftSort = JobSort.relevance;
    });
  }

  /// Applies the draft to the shared provider (query untouched) and pops.
  /// Set-valued fields are applied by toggling only the options whose
  /// membership differs from the provider's current state.
  void _applyDraft() {
    final notifier = ref.read(filtersProvider.notifier);
    final current = ref.read(filtersProvider);
    for (final option in _locations) {
      if (_draftLocations.contains(option) !=
          current.locations.contains(option)) {
        notifier.toggleLocation(option);
      }
    }
    for (final option in _types) {
      if (_draftTypes.contains(option) != current.types.contains(option)) {
        notifier.toggleType(option);
      }
    }
    for (final option in _modes) {
      if (_draftModes.contains(option) != current.modes.contains(option)) {
        notifier.toggleMode(option);
      }
    }
    notifier.setMinSalary(_draftMinSalary);
    notifier.setMinMatchScore(_draftMinMatchScore);
    notifier.setSort(_draftSort);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget chipSection(
      String title,
      List<String> options,
      Set<String> selected,
      void Function(String) onToggle,
    ) {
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
                  onTap: () => onToggle(option),
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [
          TextButton(
            onPressed: _clearDraft,
            child: const Text('Clear all'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            chipSection(
              'Location',
              _locations,
              _draftLocations,
              (value) => _toggleDraft(_draftLocations, value),
            ),
            chipSection(
              'Employment type',
              _types,
              _draftTypes,
              (value) => _toggleDraft(_draftTypes, value),
            ),
            chipSection(
              'Work mode',
              _modes,
              _draftModes,
              (value) => _toggleDraft(_draftModes, value),
            ),
            Text(
              'Minimum salary — ₹${_draftMinSalary.toInt()} LPA',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Slider(
              value: _draftMinSalary,
              min: 0,
              max: 20,
              divisions: 20,
              label: '₹${_draftMinSalary.toInt()} LPA',
              onChanged: (value) =>
                  setState(() => _draftMinSalary = value),
            ),
            const SizedBox(height: 8),
            Text(
              'Minimum match score — $_draftMinMatchScore%',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Slider(
              value: _draftMinMatchScore.toDouble(),
              min: 0,
              max: 100,
              divisions: 10,
              label: '$_draftMinMatchScore%',
              onChanged: (value) =>
                  setState(() => _draftMinMatchScore = value.toInt()),
            ),
            const SizedBox(height: 8),
            Text(
              'Sort by',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<JobSort>(
              segments: [
                for (final sort in JobSort.values)
                  ButtonSegment(
                    value: sort,
                    label: Text(
                      sort == JobSort.relevance
                          ? 'Relevance'
                          : sort == JobSort.newest
                              ? 'Newest'
                              : sort == JobSort.salaryHigh
                                  ? 'Salary ↓'
                                  : 'Salary ↑',
                    ),
                  ),
              ],
              selected: {_draftSort},
              onSelectionChanged: (s) => setState(
                () => _draftSort = s.isEmpty ? _draftSort : s.first,
              ),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Show Results',
              onPressed: _applyDraft,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
