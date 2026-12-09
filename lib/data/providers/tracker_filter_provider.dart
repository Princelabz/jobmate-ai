import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/application.dart';

/// The tracker screen's status filter (null = all statuses).
/// Kept as plain UI state — intentionally not persisted.
final trackerFilterProvider = StateProvider<ApplicationStatus?>(
  (ref) => null,
);
