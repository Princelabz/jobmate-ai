-- JOBMATE AI — Phase 2 initial schema (Supabase / PostgreSQL)
-- Run once in the Supabase Dashboard: SQL Editor -> New query -> paste
-- this file -> Run. It is idempotent for tables/policies where marked,
-- but re-running will fail on CREATE TABLE if tables already exist;
-- for a fresh Phase 2 project, run it exactly once.
--
-- Source of truth: docs/ARCHITECTURE.md §4.1 (table list) and
-- lib/data/models/ (UserProfile, Job, ApplicationItem/ApplicationStatus,
-- ResumeData, NotificationItem). Field names below mirror those models so
-- the Phase 2 Flutter wiring needs no translation layer.
-- No API keys, no sample/mock jobs, no seed data in this file.

-- ---------------------------------------------------------------------------
-- Profiles: one row per Supabase Auth user.
-- ARCH §4.1 calls this table `users`; it is named `profiles` here because
-- Supabase already owns `auth.users` — id references auth.users(id).
-- Columns mirror UserProfile in lib/data/models/user_profile.dart.
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  name text not null default '',
  phone text,
  headline text,
  education text not null default '',
  experience_years int not null default 0 check (experience_years >= 0),
  skills text[] not null default '{}',
  preferred_roles text[] not null default '{}',
  preferred_locations text[] not null default '{}',
  salary_expectation_lpa numeric(6, 2) not null default 0,
  work_mode text not null default 'Hybrid'
    check (work_mode in ('Remote', 'Onsite', 'Hybrid')),
  employment_type text not null default 'Full-time'
    check (employment_type in ('Full-time', 'Part-time', 'Internship', 'Contract')),
  resume_file_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Resumes: metadata for each upload. The file itself lives in the private
-- `resumes` Storage bucket (created below); parsed_json is filled in
-- Phase 3 by the AI parser and mirrors ResumeData.
-- ---------------------------------------------------------------------------
create table if not exists public.resumes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  storage_path text not null,
  file_name text not null,
  file_size_kb int check (file_size_kb is null or file_size_kb > 0),
  parsed_json jsonb not null default '{}'::jsonb,
  version int not null default 1 check (version >= 1),
  created_at timestamptz not null default now()
);
create index if not exists resumes_user_id_idx on public.resumes (user_id);

-- ---------------------------------------------------------------------------
-- Jobs: normalised listings from authorised providers (Phase 4).
-- Duplicate detection (ARCH §4.1): provider + provider_job_id is unique.
-- Salary is stored in ₹ LPA, matching Job.salaryMinLpa / salaryMaxLpa.
-- ---------------------------------------------------------------------------
create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  provider text not null,
  provider_job_id text not null,
  title text not null,
  company text not null,
  location text not null default '',
  salary_min_lpa numeric(6, 2) not null default 0,
  salary_max_lpa numeric(6, 2) not null default 0,
  type text not null default 'Full-time'
    check (type in ('Full-time', 'Part-time', 'Internship', 'Contract')),
  mode text not null default 'Hybrid'
    check (mode in ('Remote', 'Onsite', 'Hybrid')),
  description text not null default '',
  url text,
  fetched_at timestamptz not null default now(),
  unique (provider, provider_job_id)
);
create index if not exists jobs_provider_idx on public.jobs (provider);
create index if not exists jobs_fetched_at_idx on public.jobs (fetched_at desc);

-- ---------------------------------------------------------------------------
-- Job matches: transparent 0–100 score + breakdown (Phase 5).
-- ---------------------------------------------------------------------------
create table if not exists public.job_matches (
  user_id uuid not null references public.profiles (id) on delete cascade,
  job_id uuid not null references public.jobs (id) on delete cascade,
  score int not null check (score >= 0 and score <= 100),
  matching_skills text[] not null default '{}',
  missing_skills text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, job_id)
);

-- ---------------------------------------------------------------------------
-- Applications: the 9 statuses are exactly ApplicationStatus in
-- lib/data/models/application.dart (discovered, matched, readyToApply,
-- applied, assessment, interview, offer, rejected, withdrawn).
-- submitted_at / confirmation_ref stay null until a platform confirms
-- submission — never report "applied" without confirmation (ARCH §7).
-- ---------------------------------------------------------------------------
create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  job_id uuid not null references public.jobs (id) on delete cascade,
  status text not null default 'discovered'
    check (status in ('discovered', 'matched', 'readyToApply', 'applied',
                      'assessment', 'interview', 'offer', 'rejected',
                      'withdrawn')),
  notes text,
  follow_up_at timestamptz,
  applied_at timestamptz,
  submitted_at timestamptz,
  confirmation_ref text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, job_id)
);
create index if not exists applications_user_id_idx
  on public.applications (user_id, updated_at desc);

-- ---------------------------------------------------------------------------
-- Saved jobs.
-- ---------------------------------------------------------------------------
create table if not exists public.saved_jobs (
  user_id uuid not null references public.profiles (id) on delete cascade,
  job_id uuid not null references public.jobs (id) on delete cascade,
  saved_at timestamptz not null default now(),
  primary key (user_id, job_id)
);

-- ---------------------------------------------------------------------------
-- Notifications: type values mirror NotificationItem
-- (job, application, interview, system). Delivery via FCM is Phase 7;
-- this table is the in-app inbox mirror.
-- ---------------------------------------------------------------------------
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null default 'system'
    check (type in ('job', 'application', 'interview', 'system')),
  title text not null,
  body text not null default '',
  read boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_id_idx
  on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Auto-apply rules (Phase 6): one row per user. Enforced server-side in
-- Phase 6, not just in the app UI. approval_mode: 'manual' (prepare only,
-- user approves each) or 'auto' (authorised integrations only).
-- ---------------------------------------------------------------------------
create table if not exists public.auto_apply_rules (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  enabled boolean not null default false,
  min_score int not null default 70 check (min_score >= 0 and min_score <= 100),
  max_daily int not null default 5 check (max_daily >= 0),
  roles text[] not null default '{}',
  locations text[] not null default '{}',
  min_salary numeric(6, 2) not null default 0,
  approval_mode text not null default 'manual'
    check (approval_mode in ('manual', 'auto')),
  selected_resume_id uuid references public.resumes (id) on delete set null,
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- updated_at maintenance.
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists job_matches_set_updated_at on public.job_matches;
create trigger job_matches_set_updated_at
  before update on public.job_matches
  for each row execute function public.set_updated_at();

drop trigger if exists applications_set_updated_at on public.applications;
create trigger applications_set_updated_at
  before update on public.applications
  for each row execute function public.set_updated_at();

drop trigger if exists auto_apply_rules_set_updated_at on public.auto_apply_rules;
create trigger auto_apply_rules_set_updated_at
  before update on public.auto_apply_rules
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Row Level Security: a signed-in user can only touch their own rows.
-- jobs are readable by any signed-in user; only the backend (service role,
-- which bypasses RLS) writes them. No insert policy on jobs is intentional.
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.resumes enable row level security;
alter table public.jobs enable row level security;
alter table public.job_matches enable row level security;
alter table public.applications enable row level security;
alter table public.saved_jobs enable row level security;
alter table public.notifications enable row level security;
alter table public.auto_apply_rules enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "own resumes" on public.resumes;
create policy "own resumes" on public.resumes
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "jobs readable by signed-in users" on public.jobs;
create policy "jobs readable by signed-in users" on public.jobs
  for select using (auth.role() = 'authenticated');

drop policy if exists "own job matches" on public.job_matches;
create policy "own job matches" on public.job_matches
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own applications" on public.applications;
create policy "own applications" on public.applications
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own saved jobs" on public.saved_jobs;
create policy "own saved jobs" on public.saved_jobs
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own notifications" on public.notifications;
create policy "own notifications" on public.notifications
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own auto-apply rules" on public.auto_apply_rules;
create policy "own auto-apply rules" on public.auto_apply_rules
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Storage: private `resumes` bucket, PDF/DOCX only, 5 MB limit
-- (ARCH §4.2). Files are stored under <user_id>/<filename> so the
-- policies below can check the first path segment against auth.uid().
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('resumes', 'resumes', false, 5242880,
        array['application/pdf',
              'application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
on conflict (id) do nothing;

drop policy if exists "own resume files" on storage.objects;
create policy "own resume files" on storage.objects
  for all using (bucket_id = 'resumes'
                 and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'resumes'
              and (storage.foldername(name))[1] = auth.uid()::text);
