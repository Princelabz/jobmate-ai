# JOBMATE AI — Functionality Audit

Audited 2026-11-19. Method: every Dart file read (52 files), every
interactive element checked against its handler, every `context.go/push`
target verified against the router, providers and models read line by
line. Baseline at audit time: `flutter analyze` clean, `flutter test`
9/9 passing — so every finding below is logic/behaviour, not syntax.

**Headline:** no button in the app is literally dead (`onPressed: () {}`).
Every control is wired to *something*. The real problems are deeper:
login stamps every user as the fictional sample persona; resume upload
picks no file; resume "analysis" is hardcoded and discards edits;
auto-apply rules and notification preferences are local-only and reset
on leaving the screen; nothing persists across a restart; the AI
assistant's "skill gap" reply contains fabricated specifics; and
several labels promise things that do not happen ("rules saved",
"a reset link is on its way", "Resume saved").

Severity: HIGH = wrong data shown to the user, or a core feature that
does not do what it claims. MEDIUM = feature works but misleads, loses
work, or is half-wired. LOW = cosmetic, latent, or edge-case.

---

## A. Authentication

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| A1 | HIGH | **Sign-in stamps every user as the fictional sample persona.** `signIn(email)` sets `state = sampleUser.copyWith(email: email)` — every login becomes "Alex Sharma" (name, phone, headline, skills, roles, salary 5 LPA). Only the email is the user's. | `data/providers/auth_provider.dart:20-22`, `data/sample/sample_user.dart` |
| A2 | HIGH | **No real authentication.** Any syntactically valid email + any 6+ char password signs in. Password is validated by the form, then discarded — never passed to the provider, never checked, never stored. No error path exists (wrong password / unknown account cannot fail). | `features/auth/login_screen.dart:57-65`, `data/providers/auth_provider.dart` |
| A3 | HIGH | **Register creates no account anywhere.** No duplicate-email check, no backend, no verification email. Password validated then discarded. | `features/auth/register_screen.dart:34-48`, `data/providers/auth_provider.dart:24-29` |
| A4 | MED | Forgot-password **sends no email** and the confirmation card ("a reset link is on its way") directly contradicts the snackbar's own "(demo — no email is actually sent)". No "Back to sign in" button; "Resend" repeats with no rate limit; `_sent` never resets. | `features/auth/forgot_password_screen.dart:32-45,98-118` |
| A5 | MED | Router `redirect` is **never re-evaluated on auth change** — no `refreshListenable`. Works today only because screens manually `go()` after sign-in/out. A sign-out without navigation leaves the user on a guarded route. | `core/router/app_router.dart:39-42` |
| A6 | MED | **No onboarding-completion gate.** A signed-in user can `go('/home')` and skip profile/resume setup entirely. | `core/router/app_router.dart:41-61` |
| A7 | LOW | Signed-in users can still visit `/forgot-password` (omitted from the signed-in redirect list). | `core/router/app_router.dart:53-58` |
| A8 | LOW | Register "Sign in" uses `context.pop()` — dead on direct deep-link to `/register` (nothing to pop). | `features/auth/register_screen.dart:169-171` |
| A9 | LOW | Signed-out deep links to `/profile-setup` etc. lose their destination (no `?from=`); after login the user lands on `/home`. | `core/router/app_router.dart:44-52` |
| A10 | LOW | Onboarding page dots are display-only, not tappable. | `features/auth/onboarding_screen.dart:110-125` |
| A11 | LOW | No `errorBuilder` — unknown paths fall through to GoRouter's default error screen. | `core/router/app_router.dart` |

**Working in this area:** login/register validation (email regex, password ≥ 6, confirm must match); password-visibility toggles; loading state disables the button while "submitting"; splash auto-advance (2 s, `mounted` guard); onboarding Next/Skip/PageView.

## B. Onboarding — profile setup & resume

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| B1 | HIGH | **Resume upload picks no file.** No `file_picker` dependency, no picker code anywhere. "Pick PDF"/"Pick DOCX" just set a hardcoded filename string. No type/size validation (the "PDF or DOCX, up to 5 MB" label is unenforced), no remove/re-pick control. | `features/onboarding/resume_upload_screen.dart:20-31,85-99`, `pubspec.yaml` |
| B2 | HIGH | **Resume analysis is fully hardcoded.** `initState` builds a fixed `ResumeData(fileName: 'Alex_Sharma_Resume.pdf', 184 KB, …)`. It never reads the provider's `resumeFileName` or any file. Picking DOCX still shows the PDF name. Direct navigation shows the identical sample. | `features/onboarding/resume_analysis_screen.dart:30-55` |
| B3 | HIGH | **Resume-analysis edits are discarded.** Summary/skills edits live only in local state; "Confirm & Continue" only saves the (hardcoded) filename string, then shows a misleading "Resume saved. Welcome to JOBMATE AI!" snackbar. There is no provider/repository for `ResumeData`. | `features/onboarding/resume_analysis_screen.dart:211-223` |
| B4 | HIGH | **Profile edit overwrites the user's data with defaults.** The form never prefills from the existing profile: controllers start blank/`'0'`/`'5'`, skills/roles/locations/work-mode default to `{'Python','SQL'}` / `{'Data Analyst'}` / `{'Bengaluru'}` / `Hybrid`. Editing destroys real education/skills/roles/locations/salary unless re-entered. Name, email, headline, phone have no editable fields at all. | `features/onboarding/profile_setup_screen.dart:28-63,85-110` |
| B5 | MED | **Post-save flow is wrong for editing.** `_submit` unconditionally goes to `/resume-upload` — an editing user is forced into onboarding with no return to `/profile` and no "Profile saved" confirmation. | `features/onboarding/profile_setup_screen.dart:85-110` |
| B6 | MED | Required-checks masked by pre-selected defaults (`_skills`, `_roles` start non-empty, so the ≥1 skill/role error is unreachable unless the user deselects everything). Locations are not validated at all (zero locations submits fine). Experience defaults `'0'`, salary `'5'` pass without input. | `features/onboarding/profile_setup_screen.dart:28-63,90-108` |
| B7 | LOW | "Analyse My Resume" is not disabled with no file picked — label promises analysis, delivers a snackbar. | `features/onboarding/resume_upload_screen.dart:130-143` |
| B8 | LOW | Resume-analysis summary `onChanged` has no `setState`; add-skill silently ignores empty/duplicate input; removing all skills leaves a bare "Skills (0)" header; only summary + skills are editable (education/experience/projects/certifications/tools are read-only). | `features/onboarding/resume_analysis_screen.dart:145-155,171-197` |
| B9 | LOW | Profile-setup signed-out fallback would create and store a blank profile, effectively signing in an anonymous user without auth (unreachable in normal flow). | `features/onboarding/profile_setup_screen.dart:99-101` |
| B10 | LOW | "Skip for now" bypasses validation and saves nothing; profile stays sample/blank. | `features/onboarding/profile_setup_screen.dart:282-285` |

**Working in this area:** profile-setup validation (education required, experience ≥ 0, salary > 0, ≥1 skill/role with error text); chip/segmented/dropdown controls toggle real local state; save does update the in-memory profile via `updateProfile`.

## C. Jobs — home, search, filters, details, match, saved

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| C1 | HIGH | **Search `TextField` is uncontrolled** (no controller, no `initialValue`). Clearing the query (× icon, "Clear all", empty-state action) resets the list but the typed text stays visible; navigating away and back rebuilds the field empty while the query is still active. Text and query desync both ways. | `features/jobs/job_search_screen.dart:31-32,39,94,108` |
| C2 | HIGH | **Nothing persists.** Saved jobs, filters/query, tracker additions, theme, notifications, auth — all in-memory. Restart loses everything (saved set starts empty, tracker re-seeds from samples, filters reset). No SharedPreferences/Hive/Supabase anywhere in `lib/`. | `data/providers/*.dart`, `core/router/app_router.dart` |
| C3 | MED | **Filters apply live on every tap; "Show Results" is only a back button.** Chips/sliders write straight to the shared provider. Pressing AppBar/system back keeps all changes — no way to abandon an edit, no cancel/discard. Label misleads. | `features/jobs/job_filters_screen.dart:57,111,126,153,156-158` |
| C4 | MED | **Home inherits Search filters/query with no empty state.** Home watches the shared `filteredJobsProvider`; with an excluding filter it renders both section headers and zero cards, no message, no "clear filters" action. "See all" goes to the already-filtered Search list. | `features/jobs/home_screen.dart:23,27,191-215` |
| C5 | MED | Search haystack is only title + company + location + skills. Querying `internship` matches nothing (job-007 is Internship); `remote` as a mode misses job-005 (Hyderabad / Remote mode). Description is never searched. | `data/providers/filters_provider.dart:123-126` |
| C6 | MED | **"Application link" is dead text.** `job.applyUrl` renders as a plain non-tappable `Text`. No `url_launcher` anywhere in `lib/` — even a real URL could not be opened. (Sample jobs have `applyUrl: null`, so it currently shows the honest Phase 4 placeholder.) | `features/jobs/job_details_screen.dart:150-168` |
| C7 | MED | **Match reasons are templated assertions, not computed.** The screen watches no profile provider. Reasons ("matches your preferred roles", "in your preferred locations", "fits your expectations") are hardcoded strings; only the skill count is derived — and `matchingSkills`/`missingSkills` are static sample fields, not computed against the user's resume skills. The header claim "computed from your resume — not an arbitrary AI percentage" is not substantiated. The `Remote` string-replace hack is fragile. | `features/jobs/match_explanation_screen.dart:44-51` |
| C8 | MED | `matchScore` is **not derived from the skill split** it claims to be: job-001 5/5 matching → 92; job-004 and job-007 3/5 → 85/88; job-002/005/008 1/5 → 64/58/55. | `data/sample/sample_jobs.dart`, `data/models/job.dart:40-42` |
| C9 | LOW | All three Home stat cards (Applications / Interviews / Offers) navigate to the same unfiltered `/applications`. Same for the Profile screen's Interviews tile. | `features/jobs/home_screen.dart:125,133,141`, `features/profile/profile_screen.dart:148` |
| C10 | LOW | `JobFilters.isActive` excludes `sortBy` — sort-only changes show no "Filters • active" badge / "Clear all". | `data/providers/filters_provider.dart:71-77` |
| C11 | LOW | "Clear all" (filters screen) silently wipes the search query + sort too. | `features/jobs/job_filters_screen.dart:70-73` |
| C12 | LOW | Job-not-found `EmptyState` has no action — dead end except the chrome back button. Same on the Match screen. | `features/jobs/job_details_screen.dart:38`, `features/jobs/match_explanation_screen.dart:26` |
| C13 | LOW | Job-007 (Data Science Intern) renders "₹0.2 – ₹0.3 LPA" while its description says ₹15,000–₹20,000/month stipend — no monthly-vs-annual distinction in the model. | `data/models/job.dart:57-70`, `data/sample/sample_jobs.dart` |
| C14 | LOW | `+N more` skills chip on JobCard looks tappable, does nothing; `showMatch: false` is never used; `SkillChip` without `onTap` renders in a disabled-looking state on the details screen. | `core/widgets/job_card.dart:93,16`, `features/jobs/job_details_screen.dart:146` |
| C15 | LOW | Salary filter uses the job's max (`salaryMaxLpa < min` rejects) — a straddling range passes even if its minimum is far below the threshold; `salaryHigh` sorts by max while `salaryLow` sorts by min (not inverses); salary slider max is 20 LPA so job-008 (18–26 LPA) can't be isolated. | `data/providers/filters_provider.dart:131-145` |
| C16 | LOW | Home only ever shows 7 of 9 jobs (`take(3)` + `skip(3).take(4)`). | `features/jobs/home_screen.dart:27,210` |

**Working in this area:** bottom-nav shell + 5 tabs; live search filtering; all filter chips/sliders/sort (logic correct); result count; search empty state with working "Clear filters"; save/unsave toggle with snackbar + live Saved list; job details rendering real data; match screen rendering real matching/missing skills; Apply → tracker as "Ready to Apply" with label flip; every `go()` destination resolves to a real route.

## D. Applications — tracker, history, auto-apply

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| D1 | HIGH | **Auto-apply controls are local-only and nothing persists.** Every control mutates `State` fields; no provider, no SharedPreferences, no Save button. Leaving the screen discards all changes; reopening resets to defaults. **The snackbar "Auto-apply enabled (Phase 1: rules saved, …)" is false — nothing is saved.** | `features/applications/auto_apply_settings_screen.dart:80-216` |
| D2 | MED | **No way to withdraw an application from the UI.** `ApplicationsNotifier.withdraw()` exists but has **zero callers** — dead code. Only the status-chip "Withdrawn" changes status indirectly. No delete/remove action at all. | `data/providers/applications_provider.dart:69`, `features/applications/application_tracker_screen.dart` |
| D3 | MED | Tracker cannot add applications (no add button; adding only via Job Details Apply), cannot edit notes/dates — `followUpDate` and `applicationLink` exist in the model but are never displayed or editable; `updateNotes`/`setFollowUpDate` don't exist. | `features/applications/application_tracker_screen.dart`, `data/providers/applications_provider.dart` |
| D4 | LOW | Application History is fully read-only: zero interactive elements — cannot open a job, change status, withdraw, filter, or sort. Its `EmptyState` has no action button. | `features/applications/application_history_screen.dart` |
| D5 | LOW | `addAsReadyToApply` silently no-ops on duplicate; `updateStatus`/`withdraw` silently no-op for unknown ids; `jobs[jobId]!` in `_sampleApplications` throws at provider init if a sample job id is ever renamed; `firstWhere` without `orElse` throws for an unknown id. | `data/providers/applications_provider.dart:17-18,45-69` |
| D6 | LOW | `ApplicationItem.copyWith` cannot change `id`/`job`/`appliedDate`/`applicationLink` and cannot clear `notes`/`followUpDate` (null means "keep"). | `data/models/application.dart:43-61` |

**Working in this area:** tracker status filter chips (9 statuses + All, with counts); status update via bottom-sheet chips + "Status updated" snackbar; AppBar navigation to auto-apply/history; tracker empty states; "Browse jobs" action.

## E. AI Career Assistant

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| E1 | HIGH | **The "skill gaps" reply fabricates specifics.** Hardcoded strings assert *"Scikit-learn — appears in 2 saved jobs you miss it for"* and *"A 2-week sprint on scikit-learn would raise your average match score the most"* — computed from nothing; the screen never reads `savedJobsProvider` or the profile. | `features/assistant/ai_assistant_screen.dart:43-102` |
| E2 | MED | Replies are fully scripted keyword matching (cover letter / interview / resume / skill gap / career / job description / hello, else fallback). No network, no OpenAI. Honestly labelled in-app as a preview — but the content above is not. | `features/assistant/ai_assistant_screen.dart:43-102` |
| E3 | LOW | No typing indicator during the 400 ms reply delay; no clear-chat, no suggestion chips, no copy; empty send silently no-ops; no max length; chat history is local `State` only — lost on leaving the screen; `_scrollController.animateTo` without `hasClients` check. | `features/assistant/ai_assistant_screen.dart:104-210` |

**Working in this area:** send button + keyboard submit append messages and produce a reply; scrolls to bottom after the reply.

## F. Notifications

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| F1 | MED | **Notification tap marks read but opens nothing.** A "job" notification doesn't open the job, an "application" one doesn't open the tracker, an "interview" one doesn't open anything. No deep-linking (model has no `relatedJobId`). | `features/notifications/notifications_screen.dart:60-64`, `data/models/notification_item.dart` |
| F2 | LOW | No delete/dismiss, no swipe actions, no filter by type, no pull-to-refresh. Notifications can only be marked read; nothing can create one (FCM is Phase 7). | `features/notifications/notifications_screen.dart`, `data/providers/notifications_provider.dart` |
| F3 | LOW | `NotificationItem.type` is a free `String` — a typo'd type is silently accepted. `copyWith` can only change `read`. | `data/models/notification_item.dart:18-19,24-31` |

**Working in this area:** "Mark all read" + per-item mark-read with unread dot/bold styling updating correctly; unread badge count on Home.

## G. Profile & Settings

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| G1 | MED | **All three Settings notification toggles are dead.** Local bools, `setState` only — no provider, no persistence, no effect on anything; they reset to `true` every time the screen opens. | `features/profile/settings_screen.dart:81-96` |
| G2 | MED | **Theme mode is not persisted** — resets to `ThemeMode.system` on restart. (Switching itself works instantly.) | `data/providers/theme_provider.dart`, `features/profile/settings_screen.dart:48-68` |
| G3 | LOW | Sign-out shows the "Signed out." snackbar **after** `context.go('/login')`, on a context whose route is being replaced — the snackbar may not display. No confirmation dialog before sign-out. | `features/profile/settings_screen.dart:139-148` |
| G4 | LOW | `completionPercent` counts only 8 of 13 profile fields (ignores phone, headline, experience, work mode, employment type). | `data/models/user_profile.dart:76-88` |
| G5 | LOW | `UserProfile.copyWith` cannot clear `phone`, `resumeFileName`, or `headline` (null means "keep"). | `data/models/user_profile.dart:38-67` |

**Working in this area:** theme radio switch (rebuilds the whole app immediately); logout (signs out + lands on login); profile display (guarded avatar initial, salary "—" for ≤ 0, guest fallback); stat-tile navigation (Saved / Applied wired; Interviews misleading per C9).

## H. Cross-cutting — models, widgets, providers

| # | Sev | Finding | Location |
|---|-----|---------|----------|
| H1 | HIGH | **No model has `==`/`hashCode`/`toJson`/`fromJson`.** Nothing can be serialised for persistence, caching, or API transport. | `data/models/*.dart` |
| H2 | MED | **No error handling anywhere.** No `try/catch`, no loading/error states, no router `errorBuilder`. Masked today because everything is synchronous sample data; it will surface the moment a backend is wired in. | all providers/screens |
| H3 | MED | `statusColor(String)` is stringly-typed and incomplete: labels `'Discovered'` and `'Matched'` fall through to grey, indistinguishable from unknown. No compile-time link between the enum and the switch. | `core/theme/app_colors.dart:44-52` |
| H4 | MED | `matchColor` / `MatchScoreRing` have no clamping — score > 100 draws an arc past 2π, score < 0 a negative sweep. `Job.matchScore` is unconstrained; `postedDaysAgo` can be negative ("-3 days ago"); salary ranges can be inverted (`max < min`); `salaryLabel` returns "₹X – ₹0 LPA" when max is 0. | `core/theme/app_colors.dart:37-41`, `core/widgets/match_score_ring.dart:37`, `data/models/job.dart:57-77` |
| H5 | LOW | Dead code: whole `app_text_styles.dart` file (zero usages); `LoadingState` widget (zero usages); `SecondaryButton` (zero usages); `ThemeModeNotifier.setLight/setDark/setSystem` (zero callers); `SavedJobsNotifier.isSaved` (zero callers); `AppConstants.appTagline` (zero usages). `SkillChip.onDeleted` is never passed by any caller. | see locations in file |
| H6 | LOW | `EmptyState` and `SectionHeader` render their action button whenever a label is present, even if the callback is null — a latent permanently-disabled button. `PrimaryButton` builds `Icon(null)` when no icon is passed (harmless empty slot). | `core/widgets/empty_state.dart:58-63`, `core/widgets/section_header.dart:26-32`, `core/widgets/primary_button.dart:27,44` |
| H7 | LOW | `SampleDataBanner` reads `colorScheme.tertiaryContainer`, but the theme defines no `tertiary` — the banner colour is a framework default, not a design-system colour (doc comment calls it "Yellow"). | `core/theme/app_theme.dart:34-53`, `core/widgets/sample_data_banner.dart` |
| H8 | LOW | `SegmentedButton.onSelectionChanged` does `s.first` with no empty-set guard (filters + profile setup). | `features/jobs/job_filters_screen.dart:153`, `features/onboarding/profile_setup_screen.dart:254` |

## I. Test coverage gaps (before fixes)

`test/app_test.dart` covers: sample jobs load (9), match-score transparency,
saved toggle, search/filter query + min-score + clear, splash boot,
home render, job-card bookmark toggle. **Zero tests** for: auth
(sign-in/sign-out/updateProfile), applications (add/update/withdraw),
notifications (markRead/markAllRead), theme, auto-apply, AI assistant,
profile screen, settings screen, tracker/history screens, persistence.

## J. What is blocked on credentials (not fixable in code alone)

| Feature | Blocked by |
|---|---|
| Real email/password auth against a cloud account (replaces local demo auth) | Supabase project URL + anon key — **not provided** |
| Cloud persistence of profile / saved jobs / applications (PostgreSQL) | Supabase project URL + anon key — **not provided** |
| Real resume upload to cloud storage + AI parsing | Supabase URL + anon key (Storage) and OpenAI API key — **not provided** |
| Live job listings (Adzuna / Jooble) | Adzuna app id + key, Jooble API key — **not provided** |
| Live AI assistant (GPT) | OpenAI API key — **not provided** |
| Push notifications (FCM) | Firebase project keys — **not provided** |

For each of these the fix is: implement the real wiring so it activates
the moment credentials are supplied (Supabase Auth + repository layer
reading config from env, with clear error states when unconfigured),
and make the local behaviour genuinely functional and honestly labelled
in the meantime. Local persistence (shared_preferences), local
deterministic matching, local rule-based assistant grounded in real
profile/job data, and real file picking are all implementable now.
