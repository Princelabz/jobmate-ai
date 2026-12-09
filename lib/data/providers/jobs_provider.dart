import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import '../sample/sample_jobs.dart';

/// Phase 1 job source: the sample list. Phase 4 replaces this provider's
/// implementation with the modular provider system (Adzuna / Jooble) —
/// the screens keep watching the same provider.
final jobsProvider = Provider<List<Job>>((ref) => sampleJobs);

/// Look a job up by id (used by the details + match screens).
final jobByIdProvider = Provider.family<Job?, String>(
  (ref, id) {
    final jobs = ref.watch(jobsProvider);
    for (final job in jobs) {
      if (job.id == id) return job;
    }
    return null;
  },
);
