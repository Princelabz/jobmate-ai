import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/job_card.dart';
import '../../core/widgets/sample_data_banner.dart';
import '../../data/providers/filters_provider.dart';

/// Job search: live text search over the sample list, with a filters
/// button and sort menu. Search and filters genuinely filter the list.
///
/// The search field is controlled: its [TextEditingController] is kept in
/// sync with [filtersProvider] in both directions, so clearing the query
/// (× icon, "Clear all", empty-state action) empties the visible text,
/// and returning to the screen shows the active query text.
class JobSearchScreen extends ConsumerStatefulWidget {
  const JobSearchScreen({super.key});

  @override
  ConsumerState<JobSearchScreen> createState() => _JobSearchScreenState();
}

class _JobSearchScreenState extends ConsumerState<JobSearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(filtersProvider).query,
    );
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    // Guard against redundant sets (e.g. when the provider sync below
    // writes the same text back into the controller).
    if (_controller.text != ref.read(filtersProvider).query) {
      ref.read(filtersProvider.notifier).setQuery(_controller.text);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final jobs = ref.watch(filteredJobsProvider);
    final filters = ref.watch(filtersProvider);
    final notifier = ref.read(filtersProvider.notifier);

    // Provider → controller sync: when the query changes externally
    // (× clear, "Clear all", empty-state action), mirror it into the
    // visible text field and move the cursor to the end.
    ref.listen(filtersProvider, (previous, next) {
      if (next.query != _controller.text) {
        _controller.text = next.query;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: _controller.text.length),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Search jobs')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Job title, company, skill, location…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: filters.query.isNotEmpty
                        ? IconButton(
                            onPressed: () => notifier.setQuery(''),
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.go('/search/filters'),
                        icon: const Icon(Icons.tune),
                        label: Text(
                          filters.isActive
                              ? 'Filters • active'
                              : 'Filters',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    PopupMenuButton<JobSort>(
                      tooltip: 'Sort',
                      icon: const Icon(Icons.sort),
                      initialValue: filters.sortBy,
                      onSelected: notifier.setSort,
                      itemBuilder: (context) => [
                        for (final sort in JobSort.values)
                          PopupMenuItem(
                            value: sort,
                            child: Text(sort.label),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const SampleDataBanner(compact: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${jobs.length} job${jobs.length == 1 ? '' : 's'} found',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (filters.isActive)
                  TextButton(
                    onPressed: notifier.clear,
                    child: const Text('Clear all'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: jobs.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_outlined,
                    title: 'No jobs found',
                    message:
                        'Try a different keyword or clear your filters.',
                    actionLabel: 'Clear filters',
                    onAction: notifier.clear,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: jobs.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      return JobCard(
                        job: job,
                        onTap: () => context.go(
                          AppRoutes.jobDetails('/search', job.id),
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
