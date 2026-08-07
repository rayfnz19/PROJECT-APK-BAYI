-- update_app_settings.sql
--
-- Run this in the Supabase SQL Editor whenever you want to CHANGE the
-- app_settings config values (not just seed them once).
--
-- schema.sql seeds these rows with `on conflict (key) do nothing`, which
-- is correct for a first-time setup (never overwrites something you've
-- already tweaked) - but that also means re-running schema.sql later will
-- NOT update an existing row. Use the upserts below instead when you
-- actually want to change a value.
--
-- All of this takes effect immediately, with zero app/function redeploy -
-- the Flutter app and the analyze-cry edge function both read these at
-- request time.

-- ─────────────────────────────────────────────────────────────────────────
-- 1. recording_limits
--    free_trial_enabled : turn the one-time free trial on/off entirely
--    free_trial_seconds : max recording length for the free trial
--    paid_max_seconds   : max recording length once paying with AI Credits
-- ─────────────────────────────────────────────────────────────────────────
insert into app_settings (key, value)
values (
  'recording_limits',
  '{"free_trial_enabled": true, "free_trial_seconds": 5, "paid_max_seconds": 15}'
)
on conflict (key) do update
set value = excluded.value,
    updated_at = now();

-- ─────────────────────────────────────────────────────────────────────────
-- 2. credit_pricing
--    flat_cost : how many AI Credits ONE analysis costs (flat, not per-second)
-- ─────────────────────────────────────────────────────────────────────────
insert into app_settings (key, value)
values (
  'credit_pricing',
  '{"flat_cost": 1}'
)
on conflict (key) do update
set value = excluded.value,
    updated_at = now();

-- ─────────────────────────────────────────────────────────────────────────
-- Sanity check - see what's actually live right now
-- ─────────────────────────────────────────────────────────────────────────
select key, value, updated_at from app_settings order by key;
