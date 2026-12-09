import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import '../sample/sample_jobs.dart';
import '../services/local_store.dart';
import 'jobs_provider.dart';

/// Saved-job ids, persisted in [LocalStore]. Orphaned ids (jobs that no
/// longer exist in the sample list) are dropped on load.
class SavedJobsNotifier extends StateNotifier<Set<String>> {
  SavedJobsNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static Set<String> _load(LocalStore store) {
    final saved = store.getStringList(StoreKeys.savedJobs) ?? const [];
    final validIds = sampleJobs.map((job) => job.id).toSet();
    return saved.where(validIds.contains).toSet();
  }

  void _persist() {
    unawaited(_store.setStringList(StoreKeys.savedJobs, state.toList()));
  }

  bool isSaved(String jobId) => state.contains(jobId);

  /// Returns true when the job is saved after the toggle.
  bool toggle(String jobId) {
    final next = Set<String>.from(state);
    final saved = next.add(jobId);
    if (!saved) next.remove(jobId);
    state = next;
    _persist();
    return saved;
  }
}

final savedJobsProvider =
    StateNotifierProvider<SavedJobsNotifier, Set<String>>(
  (ref) => SavedJobsNotifier(ref.watch(localStoreProvider)),
);

/// The saved jobs as full [Job] objects, in match-score order.
final savedJobsListProvider = Provider<List<Job>>((ref) {
  final jobs = ref.watch(jobsProvider);
  final savedIds = ref.watch(savedJobsProvider);
  final saved = jobs.where((job) => savedIds.contains(job.id)).toList()
    ..sort((a, b) => b.matchScore.compareTo(a.matchScore));
  return saved;
});
