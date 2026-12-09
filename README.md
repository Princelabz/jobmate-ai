# JOBMATE AI

AI-powered job discovery and automated application — Android first,
architecture ready for iOS.

> **Phase 2 (in progress, 2026-12-07)** — real Supabase backend:
> Supabase Auth (email/password, session persistence, password reset),
> PostgreSQL tables + RLS (`profiles`, `skills`, `job_preferences`,
> `resumes`, `saved_jobs`, `applications`, `notifications`), and a
> private `resumes` Storage bucket — all wired into the existing
> screens. **Pending Prince's action:** the SQL migrations have not
> been applied to the live Supabase project yet (no secret key is
> available here, by design), so profile/resume cloud features fall
> back to a clear "not connected" error until he runs them — see
> `docs/PHASE2-REPORT.md` for the exact link + steps. Full detail:
> `docs/PHASE2-REPORT.md`.
>
> **Phase 1** is complete: full Flutter project structure, Material 3
> design system (light + dark), GoRouter navigation, and all 21 screens
> working with clearly labelled sample data. No backend yet — every
> screen is functional (save, search, filter, theme switch, tracker,
> forms validate), and anything that needs a backend explains its Phase 1
> scope in the UI instead of being a dead button.

## Tech stack

- **Mobile:** Flutter + Dart, Material 3 (via the official `material_ui`
  package — Flutter 3.50 deprecated `package:flutter/material.dart`),
  `flutter_riverpod`, `go_router`, `dio` (Phase 4),
  `google_fonts` (Inter), `intl`
- **Backend (Phases 2–8):** Python FastAPI, PostgreSQL, Supabase
  Auth/Storage, Redis, Celery
- **AI (Phases 3, 5):** OpenAI API — resume parsing, semantic matching,
  cover letters, interview prep
- **Jobs (Phase 4):** Adzuna, Jooble (+ more providers later)
- **Notifications (Phase 7):** Firebase Cloud Messaging

## Setup

### Prerequisites

- Flutter SDK (stable channel, 3.47+ required — `material_ui` needs
  Flutter ≥ 3.47; verified on 3.50.0) — install from
  <https://docs.flutter.dev/get-started/install>
- Dart (bundled with Flutter)
- Android Studio (Android SDK + an emulator or a physical device), or
  Xcode for iOS

### Run

```bash
git clone <repo-url>
cd jobmate-ai
cp .env.example .env   # then fill in SUPABASE_URL + SUPABASE_PUBLISHABLE_KEY
flutter pub get
flutter run            # pick a device/emulator when prompted
```

**Config (Phase 2):** the app reads `SUPABASE_URL` and
`SUPABASE_PUBLISHABLE_KEY` from `.env` via `flutter_dotenv`
(`lib/core/config/backend_config.dart`). `.env` is gitignored and is
bundled as a Flutter asset — the publishable key is designed to be
client-side; data protection comes from Row Level Security, not from
hiding the key. Never put the `service_role` (secret) key or the
database password in `.env` or anywhere in the repo — the app never
needs them. If `.env` is missing or unconfigured, auth/profile/resume
actions show a clear "Supabase is not connected" error instead of
crashing or silently falling back to local storage.

Other useful commands:

```bash
flutter analyze        # static analysis — must be clean
flutter test           # widget + unit tests
flutter run -d chrome  # run as a web app (dev preview only)
```

## Project structure

```
lib/
  main.dart            # runApp(ProviderScope(MyApp))
  app.dart             # MaterialApp.router, themeMode from Riverpod
  core/
    config/            # BackendConfig (.env -> Supabase URL/key)
    theme/             # AppColors, AppTextStyles, AppTheme (M3 light/dark)
    router/            # GoRouter: auth flow + 5-tab shell
    constants/         # AppConstants (sample-data labels, Phase notes)
    widgets/           # PrimaryButton, JobCard, MatchScoreRing, ...
  features/
    auth/              # splash, onboarding, login, register, forgot-password,
                       # reset-password (Phase 2)
    onboarding/        # profile_setup, resume_upload, resume_analysis
    jobs/              # home, search, filters, details, match, saved
    assistant/         # AI career assistant (scripted preview in Phase 1)
    applications/      # auto-apply settings, tracker, history
    notifications/     # notifications list
    profile/           # profile, settings
    shell/             # AppShell (bottom navigation)
  data/
    models/            # Job, UserProfile, ApplicationItem, ResumeData,
                       # NotificationItem
    sample/            # sample_jobs.dart, sample_user.dart
    providers/         # Riverpod: theme, auth, jobs, saved_jobs,
                       # applications, notifications, filters
    services/          # auth_service (Supabase Auth), resume_service,
                       # local_store, match_service
    repositories/      # profile_repository, resume_repository (Phase 2)
test/
  app_test.dart        # boot, sample data, save toggle, filters, home render
docs/
  ARCHITECTURE.md      # complete architecture (all phases)
```

## Screens (21)

Splash, Onboarding, Login, Registration, Forgot Password, Profile
Setup, Resume Upload, Resume Analysis, Home Dashboard, Job Search, Job
Filters, Job Details, AI Job Match Explanation, Saved Jobs, AI Career
Assistant, Auto-Apply Settings, Application Tracker, Application
History, Notifications, User Profile, Settings.

## What's Phase 1 vs later

| Phase 1 (done) + functionality fix (2026-11-19) | Phase 2 (in progress, 2026-12-07) |
| --- | --- |
| All screens + navigation | Supabase Auth wired into the same screens — no new screens, no redesign |
| Sample jobs (labelled SAMPLE DATA) | Phase 4: real Adzuna/Jooble listings |
| Save / search / filter, persisted locally (SharedPreferences) | Saved jobs + applications still local until their tables are migrated; profile + resume are cloud-first once migrations run |
| Real local auth (hashed passwords, session persists); real file_picker resume upload + local metadata | **Replaced by real Supabase Auth** (email/password, session persistence, password reset). Local auth removed — no fake auth, no local accounts. Resume upload goes to the private `resumes` Storage bucket with metadata in PostgreSQL (blocked until migrations run — see `docs/PHASE2-REPORT.md`) |
| On-device AI matching + rule-based assistant (labelled on-device) | Phase 5: live OpenAI assistant |
| Auto-apply settings persisted on device (no submission) | Phase 6: authorized auto-apply only |
| Notifications persisted locally, tap-to-open | Phase 7: Firebase Cloud Messaging |

**Demo notes (after the 2026-11-19 functionality fix):** login and register
create real local accounts (passwords stored as salted SHA-256 hashes on
this device); the resume picker is a real file picker (PDF/DOC/DOCX, 5 MB
limit); the sample user is "Prince Kushwaha" (demo persona using Prince's
name; the email and phone shown for it are dummy values) and a registered
account replaces it entirely. Cloud auth,
cloud persistence, live listings, GPT answers and push notifications stay
blocked until the credentials in `docs/FUNCTIONALITY-REPORT.md` are
supplied. Full audit: `docs/FUNCTIONALITY-AUDIT.md`; full report:
`docs/FUNCTIONALITY-REPORT.md`.

## Phase 2 status (2026-12-07)

Done: Supabase initialised from `.env` (`flutter_dotenv`,
`SUPABASE_URL` + `SUPABASE_PUBLISHABLE_KEY`); real Supabase Auth
(register / login / logout / forgot + reset password / session
persistence / auth-state stream); migrations
`backend/supabase/001_initial_schema.sql` (8 tables + RLS + private
`resumes` bucket) and `002_skills_and_preferences.sql` (`skills`,
`job_preferences`, resume unique constraint); profile CRUD across
`profiles` + `skills` + `job_preferences`; resume upload (PDF/DOCX,
5 MB) to Storage with metadata in `resumes`, signed-URL view, delete;
all existing auth/profile/resume buttons wired to the real functions;
`flutter analyze` clean, 29/29 tests pass, `flutter build web`
succeeds (42 MB).

**Blocked on Prince:** the migrations have NOT been applied to the
live Supabase project — no secret key or database password is
available here, and none was requested. Until he runs them, profile
and resume cloud features fail with a clear error and auth works but
profile creation has nowhere to write. Exact steps:
`docs/PHASE2-REPORT.md` § "What Prince needs to do". Live verification
so far: sign-up works (test user created, confirmation email sent —
email confirmation is ON in the project), sign-in correctly rejects
unconfirmed/wrong credentials, tables confirmed absent (`PGRST205`),
no Storage buckets yet. Full report: `docs/PHASE2-REPORT.md`.

## Environment variables (Phase 2)

Phase 2 needs two values in `.env` (copy `.env.example` → `.env`):

```env
SUPABASE_URL=
SUPABASE_PUBLISHABLE_KEY=
```

Phase 4 will need the user's own keys, kept on the backend only:

```env
ADZUNA_APP_ID=
ADZUNA_APP_KEY=
JOOBLE_API_KEY=
OPENAI_API_KEY=
```

## Safety rules (all phases)

- Never scrape restricted sites or bypass access controls / CAPTCHA.
- Never store external account passwords.
- Never report an application as submitted without confirmation.
- Sample jobs are never presented as real listings.
