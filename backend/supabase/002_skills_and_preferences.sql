-- JOBMATE AI — Phase 2 migration 002: skills + job_preferences
-- Run AFTER 001_initial_schema.sql, in the Supabase Dashboard:
-- SQL Editor -> New query -> paste this file -> Run.
--
-- The brief's 7 tables are profiles, skills, resumes,
-- job_preferences, saved_jobs, applications, notifications.
-- 001 already created profiles, resumes, saved_jobs, applications,
-- notifications (plus jobs, job_matches, auto_apply_rules). This file
-- adds the two missing ones. The `profiles` table keeps its skills /
-- preferred_* columns as well — they mirror the Dart UserProfile model
-- and stay in sync with these tables (the app writes both), so older
-- reads keep working.
--
-- No API keys, no seed data in this file.

-- ---------------------------------------------------------------------------
-- Skills: one row per skill per user. `level` is optional free text
-- from the app's skill picker (Beginner / Intermediate / Advanced /
-- Expert when the user sets it).
-- ---------------------------------------------------------------------------
create table if not exists public.skills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null,
  level text check (level is null or level in
    ('Beginner', 'Intermediate', 'Advanced', 'Expert')),
  created_at timestamptz not null default now(),
  unique (user_id, name)
);
create index if not exists skills_user_id_idx on public.skills (user_id);

-- ---------------------------------------------------------------------------
-- Job preferences: one row per user. Mirrors the preference columns on
-- `profiles` (preferred_roles, preferred_locations,
-- salary_expectation_lpa, work_mode, employment_type) as the
-- normalised home for them.
-- ---------------------------------------------------------------------------
create table if not exists public.job_preferences (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  preferred_roles text[] not null default '{}',
  preferred_locations text[] not null default '{}',
  salary_expectation_lpa numeric(6, 2) not null default 0,
  work_mode text not null default 'Hybrid'
    check (work_mode in ('Remote', 'Onsite', 'Hybrid')),
  employment_type text not null default 'Full-time'
    check (employment_type in ('Full-time', 'Part-time', 'Internship', 'Contract')),
  updated_at timestamptz not null default now()
);

-- Reuse the updated_at trigger from 001 (created there).
drop trigger if exists job_preferences_set_updated_at
  on public.job_preferences;
create trigger job_preferences_set_updated_at
  before update on public.job_preferences
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Resumes: one metadata row per (user, file path), so re-uploading the
-- same file name replaces the row instead of duplicating it.
-- ---------------------------------------------------------------------------
alter table public.resumes
  add constraint resumes_user_path_unique
  unique (user_id, storage_path);

-- ---------------------------------------------------------------------------
-- Row Level Security: a signed-in user can only touch their own rows.
-- ---------------------------------------------------------------------------
alter table public.skills enable row level security;
alter table public.job_preferences enable row level security;

drop policy if exists "own skills" on public.skills;
create policy "own skills" on public.skills
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own job preferences" on public.job_preferences;
create policy "own job preferences" on public.job_preferences
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
