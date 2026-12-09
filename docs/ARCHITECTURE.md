# JOBMATE AI — Architecture

> Phase 1 document. Updated 2026-11-18. The architecture below is the
> complete target design; Phase 1 implements the frontend with sample data
> and in-memory state, and each later phase replaces one slice with the
> real backend/AI integration without changing the screens.

## 1. Product summary

JOBMATE AI is an AI-powered job discovery and automated application
mobile app (Android first, architecture ready for iOS). It discovers jobs
from authorized providers, understands the user's resume, scores each job
transparently from 0–100, prepares tailored cover letters and — only
through authorized integrations and with the user's approval — automates
application workflows.

**Hard rules, enforced at every layer:**

- Never scrape restricted websites or bypass access controls.
- Never bypass CAPTCHA, authentication protections or platform rules.
- Never store external account passwords.
- Never report an application as submitted without confirmation.
- Never show sample/mock jobs as real listings.
- Never invent qualifications, experience or match percentages.

## 2. System overview

```
┌────────────────────────────────────────────────────────────┐
│  Flutter app (Dart, Material 3)                            │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │ Presentation │  │   Domain     │  │  Data            │  │
│  │ screens +    │  │ models +     │  │ providers,       │  │
│  │ widgets      │  │ providers    │  │ repositories,    │  │
│  │ (features/)  │  │ (Riverpod)   │  │ API clients      │  │
│  └──────┬───────┘  └──────┬───────┘  └────────┬─────────┘  │
│         └────────────────┼───────────────────┘            │
│                    GoRouter + Riverpod                     │
└────────────┬───────────────────────────────┬───────────────┘
             │ HTTPS (Dio)                   │ FCM push
             ▼                               ▼
┌────────────────────────────┐   ┌──────────────────────────┐
│  FastAPI backend (Python)  │   │  Firebase Cloud          │
│  PostgreSQL · Redis ·      │   │  Messaging               │
│  Celery workers            │   └──────────────────────────┘
└──────┬───────────────┬─────┘
       │               │
       ▼               ▼
┌─────────────┐  ┌────────────────────────┐
│  Supabase   │  │  Job providers         │
│  Auth +     │  │  Adzuna · Jooble       │
│  Storage    │  │  (modular, keyed)      │
└─────────────┘  └────────────────────────┘
       │
       ▼
┌────────────────────────────┐
│  OpenAI API                │
│  resume parsing · semantic │
│  matching · cover letters  │
│  interview prep            │
└────────────────────────────┘
```

## 3. Mobile architecture (Flutter)

### 3.1 Feature-first folder structure

```
lib/
  main.dart            # runApp(ProviderScope(MyApp))
  app.dart             # MaterialApp.router, themeMode from Riverpod
  core/
    theme/             # AppColors, AppTextStyles, AppTheme (M3 light/dark)
    router/            # GoRouter: auth flow + StatefulShellRoute (5 tabs)
    constants/         # AppConstants (sample-data labels, Phase notes)
    widgets/           # PrimaryButton, JobCard, MatchScoreRing,
                       # SectionHeader, EmptyState, LoadingState,
                       # SampleDataBanner, SkillChip
  features/
    auth/              # splash, onboarding, login, register, forgot-password
    onboarding/        # profile_setup, resume_upload, resume_analysis
    jobs/              # home, job_search, job_filters, job_details,
                       # match_explanation, saved_jobs
    assistant/         # AI career assistant (chat)
    applications/      # auto_apply_settings, tracker, history
    notifications/     # notifications list
    profile/           # profile, settings
    shell/             # AppShell (bottom navigation)
  data/
    models/            # Job, UserProfile, ApplicationItem, ResumeData,
                       # NotificationItem
    sample/            # sample_jobs.dart, sample_user.dart (Phase 1 only)
    providers/         # Riverpod: theme, auth, jobs, saved_jobs,
                       # applications, notifications, filters
```

Rules:

- A feature owns its screens and never imports another feature's screens.
  Cross-feature communication goes through `data/providers`.
- `core/widgets` are dumb and reusable; they take data + callbacks.
- Screens are thin: they watch providers and render. Business logic
  lives in providers (Phase 1) and later in repositories/use-cases.

### 3.2 State management — Riverpod

| Provider | State | Phase 1 | Later |
| --- | --- | --- | --- |
| `themeModeProvider` | `ThemeMode` | In-memory | Persisted preference |
| `authProvider` | `UserProfile?` | In-memory demo | Supabase Auth + profile row |
| `jobsProvider` | `List<Job>` | Sample list | Provider-system repository |
| `filtersProvider` | `JobFilters` | In-memory | In-memory (+ saved searches) |
| `filteredJobsProvider` | `List<Job>` | Derived (query/filters/sort) | Same, over API results |
| `savedJobsProvider` | `Set<String>` | In-memory | PostgreSQL saved_jobs |
| `applicationsProvider` | `List<ApplicationItem>` | In-memory sample | PostgreSQL applications |
| `notificationsProvider` | `List<NotificationItem>` | In-memory sample | FCM + server inbox |

### 3.3 Navigation — GoRouter

- Auth flow (no shell): `/splash` → `/onboarding` → `/login` /
  `/register` / `/forgot-password` → `/profile-setup` →
  `/resume-upload` → `/resume-analysis`.
- Main shell: `StatefulShellRoute.indexedStack` with five tabs —
  Home (`/home`), Search (`/search`), Saved (`/saved`), Applications
  (`/applications`), Profile (`/profile`). Each tab keeps its own stack.
- Nested routes: `job/:id` details and `job/:id/match` explanation
  under Home, Search and Saved; `filters` under Search; `history` and
  `auto-apply` under Applications; `assistant` and `notifications`
  under Home; `settings` under Profile.
- A `redirect` guard sends signed-out users to `/login` and signed-in
  users from auth routes to `/home`.

### 3.4 Design system

- Brand: JOBMATE AI. Primary indigo `#4F46E5` (light) / `#818CF8`
  (dark). Success emerald `#10B981`, warning amber `#F59E0B`, danger
  `#EF4444`, info sky `#0EA5E9`.
- Light: background `#F6F7FB`, surface `#FFFFFF`, outline `#E5E7EB`,
  text `#111827`, secondary `#6B7280`. Dark: background `#0E1116`,
  surface `#171B22`, outline `#2A2F3A`, text `#F9FAFB`, secondary
  `#9CA3AF`.
- Typography: Inter (google_fonts). Headline 28/700, title 20/700,
  body 14, caption 12/600. Radii: cards 16, buttons 12, chips pill.
- Material 3 (`useMaterial3: true`), light + dark themes, `ThemeMode`
  switchable at runtime from Settings via Riverpod.
- Every screen showing sample data carries a visible `SAMPLE DATA`
  banner; every sample job is flagged `isSample: true`.

## 4. Backend plan (Phases 2–8)

### 4.1 FastAPI + PostgreSQL

- REST APIs with request validation (Pydantic), structured logging,
  error handling, rate limiting and API versioning (`/api/v1`).
- PostgreSQL schema (migrations via Alembic):
  - `users` (id, email, profile JSON, created_at)
  - `resumes` (id, user_id, storage_path, parsed_json, version)
  - `jobs` (id, provider, provider_job_id unique, title, company,
    location, salary_min/max, type, mode, description, url, fetched_at)
  - `job_matches` (user_id, job_id, score, matching/missing skills JSON)
  - `applications` (id, user_id, job_id, status enum, notes,
    follow_up_at, submitted_at, confirmation_ref)
  - `saved_jobs` (user_id, job_id, saved_at)
  - `notifications` (id, user_id, type, title, body, read, created_at)
  - `auto_apply_rules` (user_id, enabled, min_score, max_daily,
    roles, locations, min_salary, approval_mode)
- Duplicate detection: `provider + provider_job_id` unique; text
  similarity check on title + company + location for cross-provider
  duplicates.
- Redis: caching of provider responses and match results; Celery:
  background workers for job fetching, resume parsing, match scoring
  and notification dispatch.

### 4.2 Supabase

- **Auth:** email/password + OAuth providers; JWT validation on every
  FastAPI request. The Flutter app never sees service keys.
- **Storage:** resume uploads (PDF/DOCX, 5 MB limit, virus-scan hook),
  private buckets with signed URLs.

### 4.3 Security

- All API keys (OpenAI, Adzuna, Jooble, FCM server key) live on the
  backend only — never in the Flutter app, never in git.
- No external account passwords are stored. OAuth tokens, where a
  provider requires them, are encrypted at rest and scoped minimally.
- File uploads validated by type and size; parsed content only, never
  executed.

## 5. AI plan

### 5.1 Resume parsing (Phase 3)

- PDF/DOCX text extraction on the backend → OpenAI structured output
  (JSON schema) → `ResumeData`: personal info, education, skills,
  work experience, projects, certifications, tools, summary.
- The user reviews and corrects every field in the Resume Analysis
  screen. Missing qualifications are never invented.

### 5.2 Semantic job matching (Phase 5)

- Embeddings for the resume and each job description; cosine
  similarity as one signal among others.
- Transparent 0–100 score = weighted combination of:
  - skill compatibility (matching vs missing skills),
  - education requirements,
  - experience requirements,
  - role relevance,
  - location compatibility,
  - salary preference fit.
- Every score ships with its breakdown (matching skills, missing
  skills, eligibility gaps, reasons) — see the Match Explanation
  screen. No arbitrary percentages.

### 5.3 Generative features (Phase 5–6)

- Tailored cover letters (job + resume as context), interview
  question sets with sample answers, job-description explanations,
  skill-gap analysis and learning roadmaps — all through the AI Career
  Assistant, with clear labelling of AI-generated content.

## 6. Job provider system (Phase 4)

Modular, one adapter per provider behind a common interface:

```dart
abstract class JobProvider {
  String get name;
  Future<List<Job>> search(JobQuery query);
}
```

- Phase 4 adapters: **Adzuna** and **Jooble** (API keys from the
  user, stored server-side, injected via environment variables).
- The backend normalises every provider's response into the `Job`
  model, deduplicates, and always keeps the original provider name
  and official application link on the listing.
- Adding a provider means adding one adapter + config — no screen
  changes. Scraping restricted sites is out of scope, permanently.

## 7. Automated application engine (Phase 6)

Workflow: discover → deduplicate → evaluate eligibility → score →
select resume → generate cover letter → prepare answers → **check
whether the platform officially permits automated submission** →
submit only through authorized integrations and user-approved
workflows → record the confirmed result → notify the user.

Safety gates (non-negotiable):

- Never bypass CAPTCHA, authentication protections or access controls.
- If automated submission is unavailable for a listing, prepare the
  application and redirect the user to the official application page.
- Never report an application as submitted without a confirmation
  from the platform.
- Auto-apply settings (enable/disable, minimum match score, maximum
  daily applications, roles, locations, minimum salary, selected
  resume, approval mode) are enforced server-side, not just in the UI.

## 8. Notifications (Phase 7)

- Firebase Cloud Messaging for: new matching jobs, high-match
  opportunities, application confirmations, interview reminders,
  status changes, follow-up reminders.
- Per-category preferences in Settings; server-side fan-out via
  Celery workers; in-app inbox mirrors push content.

## 9. Testing & deployment (Phase 8)

- Flutter: widget tests (app boots, tabs reachable, sample data
  loads, filters/search/save work), golden tests for key screens,
  integration tests for the auth → onboarding → home flow.
- Backend: pytest for API, matching and provider adapters; contract
  tests for Adzuna/Jooble responses.
- CI: `flutter analyze`, `flutter test`, backend lint + tests on every
  push. Android release via `flutter build appbundle`; iOS via
  `flutter build ipa` once the Apple Developer account is ready.

## 10. Phase map

| Phase | Scope | Status |
| --- | --- | --- |
| 1 | Project structure, design system, navigation, all 21 screens with labelled sample data | **Done — this repo** |
| 2 | Auth (Supabase), onboarding, PostgreSQL integration | Next |
| 3 | Resume upload (Supabase Storage) + AI parsing | Planned |
| 4 | Adzuna / Jooble integrations (needs user's API keys) | Planned |
| 5 | AI matching + recommendation engine, AI assistant live | Planned |
| 6 | Automated application workflows (authorized only) | Planned |
| 7 | FCM notifications + application tracking (live) | Planned |
| 8 | Testing, optimization, deployment | Planned |
