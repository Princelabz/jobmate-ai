/// App-wide constants for JOBMATE AI (Phase 1).
abstract final class AppConstants {
  static const String appName = 'JOBMATE AI';

  /// Shown wherever sample data appears. Phase 1 has no backend and no
  /// live job providers — sample jobs must never be mistaken for real
  /// listings. Real listings arrive in Phase 4 via Adzuna / Jooble.
  static const String sampleDataLabel = 'SAMPLE DATA';
  static const String sampleDataNote =
      'Sample data for preview. Real job listings arrive in Phase 4 '
      'via Adzuna and Jooble.';

  /// Auto-apply does not execute in Phase 1. It is built in Phase 6 and
  /// only ever submits through authorized integrations.
  static const String autoApplyPhaseNote =
      'Auto-apply executes only in Phase 6, through authorized '
      'integrations and with your approval. Nothing is submitted from '
      'this screen.';

  /// The AI assistant in Phase 1 answers from scripted sample replies.
  static const String assistantPreviewNote =
      'Preview: replies are scripted samples in Phase 1. Live AI '
      'assistance arrives with the backend in Phase 5.';

  /// Resume upload is simulated in Phase 1; real parsing is Phase 3.
  static const String resumeUploadPhaseNote =
      'Phase 1 preview: file selection is simulated. Real upload, '
      'storage and AI parsing arrive in Phase 3.';

  // ---- Limits (Phase 1 defaults, editable in Auto-Apply Settings) -------
  static const int defaultMinMatchScore = 70;
  static const int defaultMaxDailyApplications = 10;
  static const int defaultMinSalaryLpa = 3;

  // ---- Demo credentials (Phase 1 only — any email/password works) -------
  static const String demoHint =
      'Demo: any email and a password of 6+ characters works in Phase 1.';
}
