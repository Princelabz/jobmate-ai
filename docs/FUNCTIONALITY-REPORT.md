# JOBMATE AI — Functionality Report

**Date:** 2026-11-19
**Scope:** Fix the EXISTING Phase 1 app. No redesign, no new template, no deleted
features, UI preserved. Full audit at `docs/FUNCTIONALITY-AUDIT.md`.
**Backup before edits:** `~/workspace/jobmate-ai-backup-2026-11-19/` (207 MB, full copy).

## Status key

- **Working** — genuinely functional now, verified by test or browser run.
- **Partially working (local only)** — genuinely functional on this device with
  local persistence; the cloud/live half is wired but cannot activate without
  the credential named in the row.
- **Blocked (credential)** — cannot work at all until the named credential is
  supplied; nothing is faked in its place.

## Functionality table

| Feature | Status | Problem | Fix |
|---|---|---|---|
| Login | Partially working (local only) | Any email + 6-char password was accepted, password discarded, and every user was stamped as the fictional "Alex Sharma" (only the email was replaced). | Real local auth: SHA-256 salted password hashes in `AuthService` (`LocalAuthService`); unknown email and wrong password return real inline `AuthFailure` errors; session persists across restart. Cloud auth is wired (`SupabaseAuthService`, reads `SUPABASE_URL` / `SUPABASE_ANON_KEY` from dart-define) but cannot activate — **blocked: Supabase project URL + anon key**. |
| Register | Partially working (local only) | Created no account; the form only navigated onward. | Creates a real local account (name/email/password stored hashed), rejects duplicate emails, validates all fields; on success routes to profile setup. Cloud signup is wired but **blocked: Supabase project URL + anon key**. |
| Logout | Working | Sign-out had no confirmation and no visible feedback. | Confirmation dialog; session cleared, returns to login, "Signed out." shown via the root messenger. |
| Search | Working | TextField was uncontrolled — typed text and the query state desynced, and clearing the field did not clear the query. | Controlled `TextEditingController` with two-way sync to `filtersProvider`; live filtering over the job dataset (title, company, skills, type, mode, description); ×-clear resets both. Live listings remain sample data — **blocked for real listings: Adzuna app id + key, Jooble key**. |
| Filters | Working | Filters applied live with no way to cancel, and "Show Results" was only a pop; Home inherited Search filters with no empty state. | Draft-based filters: back discards the draft, "Show Results" applies, "Clear all" resets the draft; sort by match / salary / date; filters persist locally; `isActive` includes sort. |
| Job Details | Working | "Application link" was dead text; no job-not-found state. | Apply link is tappable via `url_launcher` when a job has one (sample jobs show the honest Phase 4 placeholder when null); not-found route shows an EmptyState with "Browse jobs"; match ring clamped 0–100. |
| AI Matching | Partially working (local only) | Match reasons were templated, not computed, and `matchScore` was not derived from the profile's skills. | Deterministic on-device scoring in `match_service.dart`: up to 70 skill points + 10 role + 10 location + 10 salary; real matching / missing skills listed with met/unmet icons; labelled "On-device match" (or "Sample score" with no profile skills). GPT-powered matching **blocked: OpenAI API key**. |
| Saved Jobs | Working | Save/unsave was in-memory only and lost on restart. | Real persistence via `SharedPreferences` (`SavedJobsNotifier`); orphan entries filtered; unsave works; Saved tab lists saved jobs (verified in the browser smoke test). |
| Job Application | Partially working (local only) | "Apply" only flipped a label in memory; `withdraw()` was dead code with zero callers. | Apply adds a real tracker entry (`addAsReadyToApply`, persisted); details button flips to "Tracked — View Applications" and navigates to the tracker; withdraw / remove (with confirmation) / notes / follow-up date all wired and persisted. Real submission to employer portals is not possible without a backend — **blocked: Supabase URL + anon key, Adzuna/Jooble keys** (auto-apply is Phase 6). |
| Application Tracker | Working | Filter chips did not filter; no way to withdraw, remove, edit notes, or set a follow-up. | Chips read/write `trackerFilterProvider`; bottom sheet adds Withdraw, Remove with confirmation, notes editing, follow-up date picker/clear; history cards are tappable to the job. |
| AI Assistant | Partially working (local only) | "Skill gaps" reply fabricated specifics ("Scikit-learn — appears in 2 saved jobs you miss it for"). | Real rule-based assistant grounded in the actual profile, saved jobs, and computed matches: skill gaps with true per-skill counts, cover-letter draft from the real profile + top-matching job, interview questions from real required skills, top-3 recommendations with real scores; labelled "(On-device preview — computed from your profile and saved jobs on this device.)"; history persisted (cap 50). GPT answers **blocked: OpenAI API key**. |
| Auto-Apply | Partially working (local only) | Controls were local-only but showed a false "rules saved" snackbar implying a backend. | Rules persist on device (`autoApplyProvider`); copy now says truthfully "saved on this device" with a Phase 6 note. No application is ever submitted automatically. Real auto-apply **blocked: Supabase URL + anon key, Adzuna/Jooble keys, OpenAI key**. |
| Notifications | Partially working (local only) | Tap marked read but opened nothing; all three Settings toggles were dead. | Tap navigates by type (job → details, application → tracker, interview → tracker filtered to interview, system → details dialog); swipe-to-dismiss deletes; list persists. Push notifications **blocked: Firebase keys**. |
| Profile Edit | Working | Edit overwrote fields with defaults and forced the user into resume-upload. | Edit mode prefills the real stored profile (name, headline, phone, skills, education, experience, locations validated); save returns to /profile with "Profile saved"; skip is offered only in onboarding mode. Completion % is computed from 13 real fields. |
| Resume Upload | Partially working (local only) | Picked no file (no file_picker dependency); analysis was fully hardcoded sample data and discarded edits. | Real file selection via `file_picker` (PDF/DOC/DOCX, 5 MB limit, name + size shown, Remove control); metadata stored locally; analysis seeded from the real stored resume and edits persist; empty state when no resume. Cloud upload is wired (`uploadToCloud()` against the `resumes` bucket) but **blocked: Supabase project URL + anon key**. |
| Settings | Working | Theme was not persisted; notification toggles were dead. | Theme (light/dark/system) persists; all three notification toggles use the persisted `notificationPrefsProvider` with a Phase 7 caption; sign-out has a confirmation dialog. |
| Navigation | Working | Router had no `refreshListenable`, no onboarding-completion gate, no error page; back buttons were untested. | GoRouter with `_RouterRefreshNotifier`, auth redirect (signed-out → /login, signed-in → /home), onboarding gate to /profile-setup, `errorBuilder` with EmptyState → "Go home"; all 5 shell tabs and deep links verified in the browser smoke test. |
| Forgot Password | Partially working (local only) | Showed a fake "reset link sent" success for any email. | Cloud mode sends a real Supabase reset email when configured; local mode verifies the account exists, then shows a set-new-password form and never claims an email was sent. Cloud mode **blocked: Supabase project URL + anon key**. |

## What was verified

- `flutter analyze` — **No issues found.**
- `flutter test` — **22/22 passed** (9 original + 13 new in
  `test/functionality_test.dart`: auth register / wrong password / unknown
  email / duplicate registration, session persistence across a fresh
  container, saved-jobs persistence, tracker add / withdraw / notes
  persistence, auto-apply + theme persistence, computed match score — a
  profile with Python + SQL scores **58** on job-001, login validation,
  search filtering + ×-clear sync, filters draft discard-on-back vs
  apply-on-"Show Results", Apply Now flipping the label to
  "Tracked — View Applications").
- `flutter build web --release` — **succeeds** (build/web, 42 MB).
- Browser smoke test (Playwright + headless Chromium, script at
  `~/workspace/tools/browser-automation/jobmate-smoke.cjs`) — **12/12 steps
  passed** in a real browser: mount → onboarding Skip → login → empty-submit
  validation → unknown-email inline error → register → profile-setup Skip →
  resume-upload Skip → home (Top matches) → job details → bookmark "Job
  saved" → tracker listing → Saved tab → Applications tab. Screenshots in
  `/tmp/jobmate-smoke/` (lost on VM restart; the script is kept and can be
  re-run). The only failed requests in the run were Google Fonts fetches
  blocked by the sandbox egress lockdown — environmental, not app defects.

## Known limitations (honest, not defects)

- The **standard release build loads CanvasKit from Google's CDN**
  (`https://www.gstatic.com/flutter-canvaskit/...`). That is fine on a real
  device with internet. The `build/web` currently on disk is the
  **`--no-web-resources-cdn` variant** built for the sandbox smoke test
  (CanvasKit bundled locally); rebuild with the default flags for the
  normal distribution build.
- **No Android APK or device run** was possible here: no Android SDK /
  emulator in this environment, and the Linux desktop toolchain is missing
  (no clang++, ninja, GTK 3.0 dev libraries). `flutter run` on Prince's own
  device is the device check.
- **Supabase email-confirmation edge case:** if his Supabase project requires
  email confirmation, `signUp` returns no session and the user must confirm
  by email before signing in. The code handles this (no fake session), but
  it is untested against a live project.
- **file_picker / cloud upload paths are wired but only compile- and
  test-verified**, not device-verified (no device here to pick a real file
  on).
- The integration test (`integration_test/app_flow_test.dart`) mirrors the
  browser smoke flow for `flutter drive`, but `flutter drive` needs a
  WebDriver server (chromedriver) that is not available here; the Playwright
  smoke test above is the executed equivalent.
- All 9 listings remain clearly labelled **SAMPLE DATA** until Phase 4
  (Adzuna/Jooble) supplies real listings. The sample user is still the
  fictional "Alex Sharma" seed only where the user has not created an
  account; a registered account replaces it entirely.

## What Prince needs to provide

| Credential | Unlocks | Notes |
|---|---|---|
| **Supabase project URL + anon key** (paste only these two — never the `service_role` key) | Real auth (signup / login / password reset against Supabase Auth), cloud persistence of profile / saved jobs / applications / notifications, cloud resume storage in the `resumes` bucket | Phase 2 starter pack (`backend/supabase/001_initial_schema.sql`, `.env.example`, `docs/PHASE2-STARTER-PACK.md`) is already in the project; run the SQL in the Supabase dashboard, then supply the URL + anon key. The app reads them from `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…` (or the `.env` values at build time). |
| **Adzuna app id + key** | Live job listings from Adzuna (Phase 4) | — |
| **Jooble API key** | Live job listings from Jooble (Phase 4) | — |
| **OpenAI API key** | GPT-powered AI assistant answers and resume parsing (Phase 4/5) — replaces the on-device rule-based assistant, which stays as the offline fallback | Key must live on the backend, never in the app. |
| **Firebase keys** (google-services.json / GoogleService-Info.plist + FCM setup) | Push notifications (Phase 7) | Local in-app notifications already work; only push delivery needs Firebase. |

Until those arrive, everything above marked "Working" or "Partially working
(local only)" is genuinely usable on-device, and nothing in the app pretends
a backend exists.
