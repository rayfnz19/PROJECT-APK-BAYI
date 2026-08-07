-- add_parent_birth_date.sql
--
-- Migrates `profiles` from separate father/mother name+birth-date columns
-- to a single, generic, optional `parent_name` column (no birth date).
--
-- Safe to run any time, any number of times:
--   - the new column uses `if not exists`, so it never errors if already
--     there.
--   - old father/mother columns are dropped along with their data - if you
--     want to preserve existing father_name/mother_name values, copy them
--     into parent_name yourself before running this (see commented block
--     below).
--
-- Run this once in the Supabase SQL Editor (Project > SQL Editor > New
-- query > paste > Run). This is already included going forward in
-- schema.sql too, so a fresh `supabase db reset` / full re-run doesn't
-- need this separately - it's only here for an existing project that
-- still has the old father/mother columns.

alter table profiles add column if not exists parent_name text;

-- Optional: if you have existing father_name/mother_name data you want to
-- keep, uncomment one of these before dropping the old columns below.
-- update profiles set parent_name = coalesce(parent_name, father_name) where father_name is not null;
-- update profiles set parent_name = coalesce(parent_name, mother_name) where mother_name is not null;

alter table profiles drop column if exists father_name;
alter table profiles drop column if exists mother_name;
alter table profiles drop column if exists father_birth_date;
alter table profiles drop column if exists mother_birth_date;

-- Quick sanity check - should show the new column.
select column_name, data_type
from information_schema.columns
where table_name = 'profiles'
  and column_name = 'parent_name';
