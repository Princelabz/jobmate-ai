# JOBMATE AI — Phase 2 report

**Date:** 7 December 2026
**Scope:** real Supabase backend — Auth, PostgreSQL, Storage — wired
into the existing Flutter project. No new project, no redesign, no
duplicate screens.
**Project:** `~/workspace/jobmate-ai/`
**Live Supabase project:** https://cdenujtxzsckypwizhtx.supabase.co
(the URL is public; the publishable key lives only in `.env`,
gitignored, and is never printed here or anywhere else.)

## What was completed

### 1. Supabase connection (Task 1)

- `flutter_dotenv ^5.2.1` added; `.env` declared as a Flutter asset.
- `lib/core/config/backend_config.dart` — reads `SUPABASE_URL` +
  `SUPABASE_PUBLISHABLE_KEY` from `.env`; `load()` at app start,
  `isConfigured`, `markInitFailed()`. No key appears in any Dart file.
- `main.dart` loads `.env`, initialises Supabase, and shows a plain
  "Supabase is not connected" screen (with retry) instead of crashing
  if config is missing or initialisation fails.
- `.env.example` reconciled to the `SUPABASE_PUBLISHABLE_KEY` name
  (was `SUPABASE_ANON_KEY` in the starter pack).

### 2. Authentication (Task 2) — real Supabase Auth

- `lib/data/services/auth_service.dart` fully rewritten: local auth
  **removed**. `SupabaseAuthService` implements register, email/
  password sign-in, sign-out, password reset email, password update,
  session persistence (Supabase SDK), and the `authStateChanges`
  stream. Errors are mapped to plain-language messages
  (`friendlyAuthError`).
- Email confirmation: if registration returns no session, the app
  throws "Account created. Check your email and tap the confirmation
  link, then sign in." — and never signs the user in.
- `lib/data/providers/auth_provider.dart` rewritten: subscribes to
  auth events (signed-in refreshes the profile, signed-out clears,
  password-recovery sets the reset flag), `updatePassword`,
  `clearResumeFileName`.
- New `lib/features/auth/reset_password_screen.dart` + `/reset-password`
  route; the router holds the user on that screen while the recovery
  flag is set. Forgot-password screen is now cloud-only.
- Login/register copy updated — no more "local mode" wording.
- Auth state is managed with Riverpod (`authProvider`,
  `isSignedInProvider`); the router redirects signed-out users to
  `/login` and signed-in users past the auth screens.

### 3. Database (Task 3)

- `backend/supabase/001_initial_schema.sql` (starter pack, reviewed,
  unchanged): `profiles`, `resumes`, `jobs`, `job_matches`,
  `applications`, `saved_jobs`, `notifications`, `auto_apply_rules` —
  UUID primary keys, foreign keys, timestamps, indexes, RLS on every
  table (users only touch their own rows), private `resumes` Storage
  bucket (PDF/DOCX, 5 MB).
- **New** `backend/supabase/002_skills_and_preferences.sql`: `skills`
  table (unique `(user_id, name)`), `job_preferences` table, RLS
  policies for both, `updated_at` trigger reuse, unique constraint on
  `resumes(user_id, storage_path)`.
- **Not applied to the live project yet** — see "What Prince needs
  to do". No secret key, database password, or Management API token
  is available here, and none was requested.

### 4. User profile (Task 4)

- New `lib/data/repositories/profile_repository.dart`: fetch/save a
  profile across `profiles` + `skills` + `job_preferences`; testable
  static row mapping (`rowToProfile` / `profileToRow`).
- Profile fields persisted: name, email, phone, headline, education,
  experience years, skills, preferred roles, preferred locations,
  salary expectation (LPA), work mode, employment type, resume file
  name.
- Profile screen (unchanged design) now saves to PostgreSQL on
  "Save Changes" and shows a success/error message.

### 5. Resume storage (Task 5)

- New `lib/data/repositories/resume_repository.dart`: upload (upsert
  + content type + metadata row in `resumes`), latest resume, signed
  URL, delete (Storage object + metadata row).
- `lib/data/services/resume_service.dart` rewritten to use the
  repository with the auth user id — fixing the Phase 1 bug where the
  user's email was used as the storage path (which would have failed
  the Storage RLS policy).
- `ResumeUploadScreen` now uploads first and blocks on failure (no
  fake success). Profile screen shows the uploaded resume as a
  tappable link (signed URL) with a "Remove resume" button and
  confirmation dialog. PDF/DOCX only, 5 MB limit, validated before
  upload.

### 6. Existing UI connected (Task 6)

- Every auth/profile/resume button now calls the real functions.
  No duplicate screens, no design changes. No placeholder buttons
  remain in the auth/profile/resume flows.

### 7. Error handling (Task 7)

- Loading indicators on login/register/forgot/reset/profile-save/
  resume-upload; form validation on all auth forms; network/auth/
  database errors shown as plain-language SnackBars; success messages
  on save/upload; empty states unchanged from Phase 1.

## Test results

### `flutter analyze` — clean

```
No issues found! (ran in 8.8s)
```

### `flutter test` — 29/29 passed

| File | Tests | Result |
| --- | --- | --- |
| `test/app_test.dart` | 9 (boot, splash, home, save toggle, filters) | pass |
| `test/functionality_test.dart` | 14 (auth contract, persistence, match scoring, login validation, search, filters draft, apply flow) | pass |
| `test/phase2_test.dart` (new) | 6 (BackendConfig unconfigured-without-.env; profile row round-trip; missing-column defaults; friendly auth errors; resume record mapping) | pass |

Two bugs found and fixed during testing:
1. `flutter_dotenv` 5.x throws `NotInitializedError` from `dotenv.env`
   when `load()` was never called — `BackendConfig` now guards with
   `dotenv.isInitialized`, so the app reports "unconfigured" instead
   of crashing (this broke app boot in tests).
2. The 9 Phase 1 auth tests relied on the removed local auth — they
   were rewritten against a test-only in-memory `FakeAuthService`
   (`test/fake_auth_service.dart`, never used by the app), plus a new
   test for the email-confirmation-pending case.

### `flutter build web --release` — succeeded

Built `build/web` (42 MB). Smoke-checked by serving it locally:
`index.html` 200, `main.dart.js` 200, `assets/.env` 200. The project
URL appears only in the bundled `.env` asset, not in the compiled JS
— keys are not in code. Note: the `.env` asset is fetchable by anyone
who can load the web app; that is by design for a Supabase publishable
key (it is public), and data protection comes from RLS.

### Live verification against Supabase — partial (see below)

Verified 7 December 2026 via the Auth REST API (no key values printed):

| Check | Result |
| --- | --- |
| Auth service health | GoTrue v2.199.0, healthy |
| Sign-up | **Works.** Test user `jobmate.phase2.test@gmail.com` created (id `414e91a6-…`), confirmation email sent, no session returned |
| Email confirmation | **ON in the project** — new users must confirm before signing in (this is why no session was returned) |
| Sign-in (unconfirmed / wrong password) | Correctly rejected: `Invalid login credentials` (400) |
| Sign-in (confirmed session) | **Not yet verified** — needs the test user confirmed first (see Prince steps) |
| Password reset request | Endpoint reachable; got HTTP 429 "email rate limit exceeded" because the confirmation email had just been sent to the same address — retry after an hour, or after confirming the user |
| `profiles` table | **Missing** — `PGRST205` "Could not find the table 'public.profiles' in the schema cache" |
| `resumes` table | **Missing** — same `PGRST205` |
| All 8 probed tables | Missing (same error) — migrations not applied |
| Storage buckets | **None** — `[]` (the `resumes` bucket does not exist yet) |
| `example.com` email | Rejected by GoTrue as invalid — use a real domain for test accounts |

## What Prince needs to do

### A. Apply the migrations (required — 5 minutes)

This is the one step that unblocks profile + resume cloud features.
Nothing here can do it without a secret key, so it has to be run by
Prince in the Supabase dashboard.

1. Open: https://supabase.com/dashboard/project/cdenujtxzsckypwizhtx/sql/new
   (sign in to Supabase if asked).
2. Open the file `backend/supabase/001_initial_schema.sql` in the
   project, select all, copy, paste into the SQL Editor, click **Run**.
   Expect "Success. No rows returned."
3. Repeat with `backend/supabase/002_skills_and_preferences.sql`
   (run 001 first, then 002 — 002 depends on tables 001 creates).
4. Check Storage in the left menu: a private `resumes` bucket should
   now exist.

### B. Set the Auth redirect URLs (required for password reset)

Dashboard → Authentication → URL Configuration:
- **Site URL:** the web app URL (or `http://localhost:8321` for local
  testing).
- **Redirect URLs:** add the same URL(s), so password-reset links land
  back in the app instead of erroring.

### C. Confirm or delete the test user (your choice)

A test account was created during live verification:
`jobmate.phase2.test@gmail.com`. It is unconfirmed, so it cannot sign
in yet. Either:
- **Confirm it** (Dashboard → Authentication → Users → open the user
  → "Confirm email") — then tell me, and I will finish the live
  verification (sign-in, session persistence, profile save/read,
  resume upload/list/delete, sign-out, protected-screen redirect).
- **Or delete it** (same page → Delete user) if you would rather I
  re-test with a fresh account later.

### D. After A is done — tell me

Once the migrations are applied, say the word and I will re-run the
live verification end to end (profile + storage) and report the
results. Until then, profile/resume cloud actions in the app will
fail with a clear error, not silently.

## What was NOT tested (honest limits)

- **No APK / no on-device run.** There is no Android SDK or emulator
  here, so nothing was run on a phone. The web build + tests are the
  verification that exists; `flutter run` on Prince's device is still
  the real device check. A web check is never presented as a device
  check.
- **No live profile save/read or resume upload.** Blocked on the
  migrations (step A). The code paths are covered by unit tests
  (mapping, repository structure) but not by a live database round-trip.
- **No live sign-in session.** Blocked on the test user being
  unconfirmed (step C) — sign-up and rejection paths were verified
  live, the successful sign-in was not.
- **No live password-reset email.** Rate-limited after the confirmation
  email (step C / retry later).
- **No browser smoke test of the built web app.** The build was served
  and its files fetched (200s), but no one clicked through the UI in a
  browser here. The app's own widget tests cover the flows; the
  in-browser run is still Prince's check.
- Saved jobs / applications / notifications are still persisted
  locally (SharedPreferences) — their cloud tables exist in the
  migrations but the providers were not switched over in this phase;
  that is a follow-up, not a regression.

## Files changed / added

- `lib/core/config/backend_config.dart` (new)
- `lib/data/services/auth_service.dart` (rewritten — Supabase only)
- `lib/data/providers/auth_provider.dart` (rewritten)
- `lib/data/repositories/profile_repository.dart` (new)
- `lib/data/repositories/resume_repository.dart` (new)
- `lib/data/services/resume_service.dart` (rewritten — repository +
  auth user id)
- `lib/core/router/app_router.dart` (reset-password redirect)
- `lib/features/auth/reset_password_screen.dart` (new)
- `lib/features/auth/forgot_password_screen.dart` (cloud-only)
- `lib/features/auth/login_screen.dart`, `register_screen.dart`
  (copy only), `lib/features/profile/profile_screen.dart`,
  `lib/features/onboarding/resume_upload_screen.dart` (wired to real
  functions), `lib/main.dart` (Supabase init + not-connected screen)
- `backend/supabase/002_skills_and_preferences.sql` (new)
- `pubspec.yaml` (`flutter_dotenv ^5.2.1`, `.env` asset), `.env.example`
  (reconciled to `SUPABASE_PUBLISHABLE_KEY`)
- `test/fake_auth_service.dart`, `test/phase2_test.dart` (new);
  `test/functionality_test.dart` (auth tests rewritten against the fake)
- `README.md`, `docs/PHASE2-STARTER-PACK.md` (status updated)


---

## Addendum — Live end-to-end verification (8 Dec 2026, 01:30–02:44 IST)

Test user A: `jobmate.phase2.verify@gmail.com` (created 7 Dec 23:42 IST, confirmed 8 Dec 01:04 IST). User B `jobmate.phase2.test@gmail.com` used read-only for Test 8; untouched. Real Supabase operations only, no mocks. Full scripts/evidence: `~/workspace/jobmate-verify/`.

### Bugs found and fixed

1. **Missing `authenticated` table grants (blocker).** Migrations 001/002 created the tables and RLS policies but never granted privileges to the `authenticated` role, so every signed-in table request failed HTTP 403 / Postgres 42501 "permission denied for table". Fixed by new migration `backend/supabase/003_grants.sql` (SELECT/INSERT/UPDATE/DELETE on the 9 user tables, SELECT-only on `jobs`, no anon grants, RLS unchanged), applied in the dashboard SQL editor 8 Dec ~01:26 IST and verified by query. 403/42501 confirmed gone in the re-run.
2. **Restart routing race (real app bug).** After an app restart, a signed-in user with a complete profile landed on the empty profile-setup form and stayed there (race between the 2 s splash timer and async `refreshProfile()`; `ProfileSetupScreen` snapshots the profile once in `initState`; the router judged the half-loaded profile as incomplete). Fixed in `lib/data/providers/auth_provider.dart` and `lib/core/router/app_router.dart`: `AuthNotifier` gained `isInitialLoadDone` (false until the startup `refreshProfile()` settles) and the router's `profileIncomplete` check now requires it. Verified by probe: reload with a complete profile lands on `/home` and stays there. `flutter analyze` clean, `flutter test` 29/29 passed (independently re-verified by the main agent).

### Results

| Test | Result | Evidence | Remaining issue |
|---|---|---|---|
| TEST 3 — Sign-in | PASS | Signed in via the app UI; landed on `#/home`; session token in localStorage. | None. |
| TEST 4 — Session persistence | PASS | Full browser close + reopen: landed on `#/home`, no login screen; session token present. | None. |
| TEST 5 — Profile update in PostgreSQL | PASS | Profile edited in the app ("Profile saved."). PostgreSQL `profiles` row for user A: name "Test Verify User", headline "Aspiring Data Analyst", education "B.Sc. Data Science, KES Shroff College", experience_years 0, salary_expectation_lpa 4, skills [Python, SQL, Pandas], preferred_roles [Data Analyst, Business Analyst], preferred_locations [Mumbai, Pune], work_mode Hybrid, employment_type Full-time. `skills` and `job_preferences` rows match. | None. |
| TEST 6 — PDF resume upload | PASS | test-resume.pdf uploaded via the app. Storage list under `<user-A-uid>/` shows test-resume.pdf, 806 bytes, application/pdf. `resumes` row: storage_path `<uid>/test-resume.pdf`, file_size_kb 1, version 1. | None. |
| TEST 7 — Resume view + delete | PASS | Delete verified: "Resume removed.", Storage list empty, `resumes` rows for user A now 0. | View only weakly evidenced (in-app tap opens an external viewer; signed-URL fetch returned unknown in headless mode). Re-check view on a real device. |
| TEST 8 — Cross-user privacy | PASS | As user A, PostgREST reads of user B's rows all returned [] HTTP 200 (profiles, resumes, saved_jobs, applications); Storage list under user B's prefix []. Anonymous read of profiles: HTTP 401 / 42501 — fail-closed. RLS + grants deny cross-user and anonymous access. | None. |
| TEST 9 — Logout + protected screens | PASS | Logged out via Settings; session token absent afterwards. Protected routes while signed out (/home, /profile, /applications, /saved, /search) all redirect to onboarding/login. | None. |
| TEST 10 — Password reset + redirect | PARTIAL | Forgot-password screen renders and the request reaches Supabase. But Supabase rejects the reset for this test address with HTTP 400 `email_address_invalid` — almost certainly bounce suppression from its bounced confirmation email (project carries a Supabase bounce-back warning). The same endpoint returns HTTP 200 for a real Gmail address. Redirect wiring verified in code: `resetPasswordForEmail` passes no `redirectTo` (uses Site URL http://localhost:8321); `auth_provider` sets `passwordRecovery=true` on `PASSWORD_RECOVERY`; router redirects to `/reset-password` while set. | (1) No reset email can be delivered to this test account, so the email-link click and the /reset-password landing remain UNTESTED — needs a real inbox. (2) Repeated verification attempts tripped GoTrue's per-address rate limit (HTTP 429) — a rate-limiter artifact, not an app failure. |
| Deep-link check (Android) | PASS (web-only) | Project has ONLY a `web/` folder — no `android/`/`ios/` folder, no AndroidManifest, no intent filter, no custom scheme; `pubspec.yaml` has no app-links plugin. Site URL http://localhost:8321 is web-preview-only. | Android deep-link redirect does not exist yet — set up when the Android build is created; needs Prince's choice of scheme. |

### Remaining Phase 2 gaps

- Test 10's email-link click (needs a real inbox — use a valid address, e.g. a +tag on Prince's Gmail, for any future test account).
- Test 7's resume view (re-check on a real device).
- Android deep-link setup (needs the Android platform folder + Prince's scheme choice).
- Cosmetic observation: after pushing to `/forgot-password`, the URL hash stays `#/login` while the screen changes — refreshing there would lose the screen. Does not block the flow.
