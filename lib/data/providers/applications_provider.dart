import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/application.dart';
import '../sample/sample_jobs.dart';
import '../services/local_store.dart';

/// Sample applications covering all nine statuses, so the tracker and
/// history screens render real pipeline states in Phase 1.
List<ApplicationItem> _sampleApplications() {
  final now = DateTime.now();
  final jobs = {for (final job in sampleJobs) job.id: job};
  ApplicationItem? item(
    String id,
    String jobId,
    ApplicationStatus status,
    int daysAgo, {
    String? notes,
  }) {
    final job = jobs[jobId];
    if (job == null) return null;
    return ApplicationItem(
      id: id,
      job: job,
      status: status,
      appliedDate: now.subtract(Duration(days: daysAgo)),
      notes: notes,
    );
  }

  return [
    item('app-001', 'job-001', ApplicationStatus.interview, 9,
        notes: 'HR round done. Technical round on Friday.'),
    item('app-002', 'job-004', ApplicationStatus.applied, 6),
    item('app-003', 'job-003', ApplicationStatus.assessment, 4,
        notes: 'Online test link received.'),
    item('app-004', 'job-007', ApplicationStatus.offer, 12,
        notes: 'Offer letter received — stipend ₹18,000/month.'),
    item('app-005', 'job-002', ApplicationStatus.rejected, 15),
    item('app-006', 'job-006', ApplicationStatus.matched, 1),
    item('app-007', 'job-009', ApplicationStatus.readyToApply, 0),
    item('app-008', 'job-005', ApplicationStatus.discovered, 0),
    item('app-009', 'job-008', ApplicationStatus.withdrawn, 20,
        notes: 'Withdrew — relocation not possible right now.'),
  ].whereType<ApplicationItem>().toList();
}

/// Tracked applications, persisted in [LocalStore]. On first launch the
/// list is seeded from [_sampleApplications] and the seed is persisted,
/// so later launches load the user's (possibly edited) list instead of
/// re-seeding.
class ApplicationsNotifier extends StateNotifier<List<ApplicationItem>> {
  ApplicationsNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static List<ApplicationItem> _load(LocalStore store) {
    final saved = store.getJsonList(StoreKeys.applications);
    if (saved.isEmpty) {
      final seed = _sampleApplications();
      unawaited(
        store.setJsonList(
          StoreKeys.applications,
          [for (final app in seed) app.toJson()],
        ),
      );
      return seed;
    }
    final parsed = <ApplicationItem>[];
    for (final json in saved) {
      try {
        parsed.add(ApplicationItem.fromJson(json));
      } catch (_) {
        // Skip a corrupt stored entry rather than losing the whole list.
      }
    }
    if (parsed.isEmpty) {
      final seed = _sampleApplications();
      unawaited(
        store.setJsonList(
          StoreKeys.applications,
          [for (final app in seed) app.toJson()],
        ),
      );
      return seed;
    }
    return parsed;
  }

  void _persist() {
    unawaited(
      _store.setJsonList(
        StoreKeys.applications,
        [for (final app in state) app.toJson()],
      ),
    );
  }

  /// Adds a job to the tracker (from the job details "Apply" action).
  /// Phase 1 records it as "Ready to Apply" — nothing is submitted.
  /// Returns false when the job is already tracked or unknown.
  bool addAsReadyToApply(String jobId) {
    if (state.any((a) => a.job.id == jobId)) return false;
    final job =
        sampleJobs.where((j) => j.id == jobId).firstOrNull;
    if (job == null) return false;
    state = [
      ApplicationItem(
        id: 'app-${DateTime.now().millisecondsSinceEpoch}',
        job: job,
        status: ApplicationStatus.readyToApply,
        appliedDate: DateTime.now(),
      ),
      ...state,
    ];
    _persist();
    return true;
  }

  /// Returns false when no application has this id.
  bool updateStatus(String id, ApplicationStatus status) =>
      _update(id, (app) => app.copyWith(status: status));

  bool withdraw(String id) =>
      updateStatus(id, ApplicationStatus.withdrawn);

  bool remove(String id) {
    if (state.every((app) => app.id != id)) return false;
    state = state.where((app) => app.id != id).toList();
    _persist();
    return true;
  }

  bool updateNotes(String id, String notes) =>
      _update(id, (app) => app.copyWith(notes: notes));

  bool setFollowUpDate(String id, DateTime date) =>
      _update(id, (app) => app.copyWith(followUpDate: date));

  bool clearFollowUpDate(String id) =>
      _update(id, (app) => app.copyWith(clearFollowUpDate: true));

  bool _update(
    String id,
    ApplicationItem Function(ApplicationItem) transform,
  ) {
    if (state.every((app) => app.id != id)) return false;
    state = [
      for (final app in state)
        if (app.id == id) transform(app) else app,
    ];
    _persist();
    return true;
  }
}

final applicationsProvider =
    StateNotifierProvider<ApplicationsNotifier, List<ApplicationItem>>(
  (ref) => ApplicationsNotifier(ref.watch(localStoreProvider)),
);

/// Applications filtered to one status (null = all).
final applicationsByStatusProvider =
    Provider.family<List<ApplicationItem>, ApplicationStatus?>(
  (ref, status) {
    final apps = ref.watch(applicationsProvider);
    if (status == null) return apps;
    return apps.where((a) => a.status == status).toList();
  },
);
