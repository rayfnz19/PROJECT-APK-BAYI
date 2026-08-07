-- =========================================================
-- Baby Translator - Reset script
-- Run this BEFORE re-running schema.sql, to clean up leftovers
-- from previous runs (old policy names, publication membership, etc.)
-- Safe to run multiple times.
-- =========================================================

-- ---- profiles ----
drop policy if exists "user bisa lihat profile sendiri" on profiles;
drop policy if exists "user bisa update profile sendiri" on profiles;
drop policy if exists "user bisa insert profile sendiri" on profiles;
drop policy if exists "profiles_select_own" on profiles;
drop policy if exists "profiles_update_own" on profiles;
drop policy if exists "profiles_insert_own" on profiles;
drop policy if exists "users can view their own profile" on profiles;
drop policy if exists "users can update their own profile" on profiles;
drop policy if exists "users can insert their own profile" on profiles;

-- ---- children ----
drop policy if exists "user cuma bisa akses anak sendiri" on children;
drop policy if exists "children_access_own" on children;
drop policy if exists "users can only access their own children" on children;

-- ---- reminders ----
drop policy if exists "user cuma bisa akses reminder sendiri" on reminders;
drop policy if exists "reminders_access_own" on reminders;
drop policy if exists "users can only access their own reminders" on reminders;

-- ---- analysis_jobs ----
drop policy if exists "user cuma bisa lihat job sendiri" on analysis_jobs;
drop policy if exists "user cuma bisa insert job sendiri" on analysis_jobs;
drop policy if exists "analysis_jobs_select_own" on analysis_jobs;
drop policy if exists "analysis_jobs_insert_own" on analysis_jobs;
drop policy if exists "users can only view their own jobs" on analysis_jobs;
drop policy if exists "users can only insert their own jobs" on analysis_jobs;

-- ---- storage.objects (cry-audio bucket) ----
drop policy if exists "user upload audio sendiri" on storage.objects;
drop policy if exists "user baca audio sendiri" on storage.objects;
drop policy if exists "storage_upload_own_audio" on storage.objects;
drop policy if exists "storage_read_own_audio" on storage.objects;
drop policy if exists "users can upload their own audio" on storage.objects;
drop policy if exists "users can read their own audio" on storage.objects;

-- ---- trigger ----
drop trigger if exists trg_analysis_jobs_updated_at on analysis_jobs;

-- ---- realtime publication membership ----
-- alter publication ... add table has no "if not exists", so we remove it
-- first (ignoring the error if it isn't a member yet) and schema.sql will
-- add it back cleanly.
do $$
begin
  alter publication supabase_realtime drop table analysis_jobs;
exception
  when undefined_object then null; -- table wasn't a member, that's fine
  when others then null;
end $$;

-- Done. You can now re-run schema.sql from scratch.

-- ---- app_settings ----
drop policy if exists "anyone can read app settings" on app_settings;

-- ---- credit_wallets / credit_transactions ----
drop policy if exists "users can view their own wallet" on credit_wallets;
drop policy if exists "users can view their own transactions" on credit_transactions;
drop trigger if exists trg_grant_signup_credits on auth.users;

do $$
begin
  alter publication supabase_realtime drop table credit_wallets;
exception
  when undefined_object then null;
  when others then null;
end $$;
