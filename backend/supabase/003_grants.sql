-- JOBMATE AI — Phase 2 migration 003: table privileges for the
-- `authenticated` role.
-- Run in the Supabase Dashboard: SQL Editor -> New query -> paste
-- this file -> Run. Run AFTER 001_initial_schema.sql and
-- 002_skills_and_preferences.sql.
--
-- Why this file exists (found by live verification, 8 Dec 2026):
-- 001/002 created the tables and enabled Row Level Security with
-- owner-only policies, but never granted the underlying table
-- privileges to the `authenticated` role. In PostgreSQL, an RLS
-- policy alone does not grant access — the role also needs the GRANT.
-- Without it every PostgREST request as a signed-in user fails with
-- HTTP 403 / Postgres error 42501 "permission denied for table X"
-- (verified for all 10 tables with a valid signed-in JWT), so the app
-- signs in at the Auth level but can never load the user's profile
-- and never leaves the login screen. RLS policies still restrict
-- every row to its owner; these grants only let the role reach the
-- tables so the policies can be evaluated.
--
-- `jobs` is SELECT-only for authenticated users by design: only the
-- backend (service role, which bypasses RLS) writes job listings.
-- No grants are given to `anon`: anonymous PostgREST reads stay
-- denied by the owner-only policies.

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.resumes to authenticated;
grant select on public.jobs to authenticated;
grant select, insert, update, delete on public.job_matches to authenticated;
grant select, insert, update, delete on public.applications to authenticated;
grant select, insert, update, delete on public.saved_jobs to authenticated;
grant select, insert, update, delete on public.notifications to authenticated;
grant select, insert, update, delete on public.auto_apply_rules to authenticated;
grant select, insert, update, delete on public.skills to authenticated;
grant select, insert, update, delete on public.job_preferences to authenticated;
