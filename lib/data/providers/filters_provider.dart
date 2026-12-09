import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import '../services/local_store.dart';
import 'jobs_provider.dart';

/// Sort options for the job list.
enum JobSort { relevance, newest, salaryHigh, salaryLow }

extension JobSortLabel on JobSort {
  String get label => switch (this) {
        JobSort.relevance => 'Most relevant',
        JobSort.newest => 'Newest first',
        JobSort.salaryHigh => 'Salary: high to low',
        JobSort.salaryLow => 'Salary: low to high',
      };
}

/// The active search + filter state. Updated by the search and filters
/// screens; [filteredJobsProvider] reacts to every change. Persisted in
/// [LocalStore] so the user's search survives a restart.
class JobFilters {
  const JobFilters({
    this.query = '',
    this.locations = const {},
    this.types = const {},
    this.modes = const {},
    this.minSalaryLpa = 0,
    this.minMatchScore = 0,
    this.sortBy = JobSort.relevance,
  });

  final String query;
  final Set<String> locations;
  final Set<String> types;
  final Set<String> modes;
  final double minSalaryLpa;
  final int minMatchScore;
  final JobSort sortBy;

  factory JobFilters.fromJson(Map<String, dynamic> json) {
    Set<String> stringSet(Object? value) {
      if (value is List) {
        return {for (final item in value) item.toString()};
      }
      return const {};
    }

    return JobFilters(
      query: json['query'] as String? ?? '',
      locations: stringSet(json['locations']),
      types: stringSet(json['types']),
      modes: stringSet(json['modes']),
      minSalaryLpa: (json['minSalaryLpa'] as num?)?.toDouble() ?? 0,
      minMatchScore: (json['minMatchScore'] as num?)?.toInt() ?? 0,
      sortBy: JobSort.values.firstWhere(
        (s) => s.name == json['sortBy'],
        orElse: () => JobSort.relevance,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'query': query,
        'locations': locations.toList(),
        'types': types.toList(),
        'modes': modes.toList(),
        'minSalaryLpa': minSalaryLpa,
        'minMatchScore': minMatchScore,
        'sortBy': sortBy.name,
      };

  bool get isActive =>
      query.isNotEmpty ||
      locations.isNotEmpty ||
      types.isNotEmpty ||
      modes.isNotEmpty ||
      minSalaryLpa > 0 ||
      minMatchScore > 0 ||
      sortBy != JobSort.relevance;

  JobFilters copyWith({
    String? query,
    Set<String>? locations,
    Set<String>? types,
    Set<String>? modes,
    double? minSalaryLpa,
    int? minMatchScore,
    JobSort? sortBy,
  }) {
    return JobFilters(
      query: query ?? this.query,
      locations: locations ?? this.locations,
      types: types ?? this.types,
      modes: modes ?? this.modes,
      minSalaryLpa: minSalaryLpa ?? this.minSalaryLpa,
      minMatchScore: minMatchScore ?? this.minMatchScore,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

class FiltersNotifier extends StateNotifier<JobFilters> {
  FiltersNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static JobFilters _load(LocalStore store) {
    final json = store.getJson(StoreKeys.filters);
    if (json == null) return const JobFilters();
    try {
      return JobFilters.fromJson(json);
    } catch (_) {
      return const JobFilters();
    }
  }

  void _persist() {
    unawaited(_store.setJson(StoreKeys.filters, state.toJson()));
  }

  void _update(JobFilters next) {
    state = next;
    _persist();
  }

  void setQuery(String query) => _update(state.copyWith(query: query));

  void toggleLocation(String location) {
    final next = Set<String>.from(state.locations);
    if (!next.add(location)) next.remove(location);
    _update(state.copyWith(locations: next));
  }

  void toggleType(String type) {
    final next = Set<String>.from(state.types);
    if (!next.add(type)) next.remove(type);
    _update(state.copyWith(types: next));
  }

  void toggleMode(String mode) {
    final next = Set<String>.from(state.modes);
    if (!next.add(mode)) next.remove(mode);
    _update(state.copyWith(modes: next));
  }

  void setMinSalary(double value) {
    final clamped = value < 0 ? 0.0 : (value > 20 ? 20.0 : value);
    _update(state.copyWith(minSalaryLpa: clamped));
  }

  void setMinMatchScore(int value) {
    final clamped = value < 0 ? 0 : (value > 100 ? 100 : value);
    _update(state.copyWith(minMatchScore: clamped));
  }

  void setSort(JobSort sort) => _update(state.copyWith(sortBy: sort));

  void clear() => _update(const JobFilters());
}

final filtersProvider =
    StateNotifierProvider<FiltersNotifier, JobFilters>(
  (ref) => FiltersNotifier(ref.watch(localStoreProvider)),
);

/// Jobs after applying the active search query, filters and sort.
final filteredJobsProvider = Provider<List<Job>>((ref) {
  final jobs = ref.watch(jobsProvider);
  final filters = ref.watch(filtersProvider);
  final query = filters.query.trim().toLowerCase();

  var result = jobs.where((job) {
    if (query.isNotEmpty) {
      final haystack =
          '${job.title} ${job.company} ${job.location} '
          '${job.skills.join(' ')} ${job.type} ${job.mode} '
          '${job.description}'
              .toLowerCase();
      if (!haystack.contains(query)) return false;
    }
    if (filters.locations.isNotEmpty &&
        !filters.locations.contains(job.location)) {
      return false;
    }
    if (filters.types.isNotEmpty && !filters.types.contains(job.type)) {
      return false;
    }
    if (filters.modes.isNotEmpty && !filters.modes.contains(job.mode)) {
      return false;
    }
    if (filters.minSalaryLpa > 0 &&
        job.salaryMaxLpa < filters.minSalaryLpa) {
      return false;
    }
    if (job.matchScore < filters.minMatchScore) return false;
    return true;
  }).toList();

  switch (filters.sortBy) {
    case JobSort.relevance:
      result.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    case JobSort.newest:
      result.sort((a, b) => a.postedDaysAgo.compareTo(b.postedDaysAgo));
    case JobSort.salaryHigh:
      result.sort((a, b) => b.salaryMaxLpa.compareTo(a.salaryMaxLpa));
    case JobSort.salaryLow:
      // Same field as salaryHigh so the two are exact inverses.
      result.sort((a, b) => a.salaryMaxLpa.compareTo(b.salaryMaxLpa));
  }
  return result;
});
