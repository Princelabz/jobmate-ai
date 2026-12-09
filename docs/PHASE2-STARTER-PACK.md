# JOBMATE AI — Phase 2 starter pack

Prepared 2026-11-19. Phase 1 (all 21 screens, verified clean) is done;
this pack removes the setup work that stood between Prince and Phase 2,
so starting it is now a ~10-minute Supabase setup plus pasting two values
back here. Nothing in this pack needs an API key, and no key is stored
anywhere in the repo.

## What was prepared

| File | What it is |
| --- | --- |
| `backend/supabase/001_initial_schema.sql` | All 8 tables from `docs/ARCHITECTURE.md` §4.1 — `profiles`, `resumes`, `jobs`, `job_matches`, `applications`, `saved_jobs`, `notifications`, `auto_apply_rules` — plus RLS policies and the private `resumes` Storage bucket (PDF/DOCX, 5 MB). Column names mirror the Dart models (`UserProfile`, `Job`, `ApplicationItem`, `ResumeData`, `NotificationItem`), so Phase 2 wiring needs no translation layer. |
| `.env.example` | The two values Phase 2 needs, with placeholders. Copy to `.env` — never commit `.env`. |
| This file | The checklist below. |

Design choices worth knowing (all traceable to the architecture doc):

- The ARCH table called `users` is implemented as `profiles`, keyed to
  `auth.users(id)` — Supabase already owns `auth.users`, so a second
  `users` table would collide with it.
- `applications.status` accepts exactly the 9 statuses from
  `ApplicationStatus` in `lib/data/models/application.dart`, and
  `submitted_at` / `confirmation_ref` stay empty until a platform
  confirms a submission — the "never report applied without
  confirmation" rule, enforced in the schema.
- `jobs` has the `UNIQUE (provider, provider_job_id)` duplicate guard
  from ARCH §4.1, and no insert policy for app users — only the backend
  (service role, which bypasses RLS) writes job rows.
- RLS is on for every table: a signed-in user can only read/write
  their own rows. Resume files live under `<user_id>/…` in the bucket
  so the Storage policy can enforce the same.

## Prince's checklist (~10 minutes)

1. **Create the project** — [supabase.com/dashboard](https://supabase.com/dashboard)
   → New project → name it `jobmate-ai` → pick the nearest region →
   set a database password (save it somewhere safe) → wait for it to
   provision.
2. **Run the schema** — in the project: SQL Editor → New query →
   paste the whole of `backend/supabase/001_initial_schema.sql` →
   Run. Expect "Success. No rows returned." If any statement errors,
   send me the error text — don't edit the SQL to work around it.
3. **Check the bucket** — Storage → you should see a private `resumes`
   bucket. (The SQL creates it; if it isn't there, tell me.)
4. **Copy two values** — Project Settings → API: the **Project URL**
   and the **anon / publishable key**. Paste those two back here.
   Do **not** send the `service_role` key — the app never needs it.
5. **That's it for setup.** No Adzuna/Jooble keys (Phase 4), no OpenAI
   key (Phases 3/5), no Firebase (Phase 7) — none of those are needed
   for Phase 2.

## What happens next, once the two values arrive

Phase 2 build, in order:

1. Add `supabase_flutter` + `flutter_dotenv`, wire `.env` (URL + anon
   key, never committed).
2. Replace the in-memory `authProvider` with Supabase Auth
   (email/password, same interface — sign in / register / sign out /
   update profile), so the login, register and forgot-password screens
   become real. The Phase 1 demo login (any email + 6-char password)
   goes away.
3. Persist profile, saved jobs and applications to the new tables, so
   they survive app restarts; add integration tests for the
   auth → onboarding → home flow.
4. Re-verify: `flutter analyze` clean, `flutter test` passing, and the
   same checks as Phase 1.

## Verification status of this pack

- Schema cross-checked against `docs/ARCHITECTURE.md` §4.1 and the
  Dart models on disk (2026-11-19); table/column/status names match.
- **Not yet run against a live Supabase project** — there is no
  Supabase project yet, and no PostgreSQL here to test-run it against.
  The first live run (step 2 above) is the real test; if Supabase
  reports an error, that error decides the fix.

## Status update — 2026-12-07 (Phase 2 build)

Prince supplied the Project URL + publishable key, and the Phase 2
build is done — see `docs/PHASE2-REPORT.md` for the full report.

- **`.env.example` reconciled:** it now uses `SUPABASE_PUBLISHABLE_KEY`
  (the name in Prince's brief and in the live `.env`), not the older
  `SUPABASE_ANON_KEY`. The app reads `.env` via `flutter_dotenv`
  (`lib/core/config/backend_config.dart`).
- **New migration:** `backend/supabase/002_skills_and_preferences.sql`
  adds the `skills` and `job_preferences` tables (the starter pack's
  001 covered the other 7) plus a unique constraint on
  `resumes(user_id, storage_path)`.
- **Checklist progress:** steps 1 and 4 are done (project exists, keys
  supplied). **Step 2 is still pending — the SQL has NOT been run
  against the live project yet** (no secret key is available here, by
  design). Run **001 first, then 002**, in the SQL Editor at
  https://supabase.com/dashboard/project/cdenujtxzsckypwizhtx/sql/new
  — full steps in `docs/PHASE2-REPORT.md`. Step 3 (bucket check)
  follows automatically once 001 runs.
- **Live probe, 2026-12-07:** all 8 probed tables returned
  `PGRST205` (not in schema cache) and Storage listed zero buckets —
  confirming the migrations are not applied. Auth is healthy
  (GoTrue v2.199.0); sign-up works and email confirmation is ON.
