-- =========================================================
-- Baby Translator - Supabase Schema (full rebuild version)
-- Run this in the Supabase SQL Editor
-- =========================================================

-- Required extensions
create extension if not exists "pgcrypto"; -- for gen_random_uuid()

-- =========================================================
-- 1. profiles (parent data, extends auth.users)
-- =========================================================
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  email text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Single, generic parent name - optional, not tied to father/mother, no
-- birth date collected. `full_name`/`email` above stay as the account
-- holder's own display name (set at sign-up), separate from this.
alter table profiles add column if not exists parent_name text;
alter table profiles drop column if exists father_name;
alter table profiles drop column if exists mother_name;
alter table profiles drop column if exists father_birth_date;
alter table profiles drop column if exists mother_birth_date;
alter table profiles drop column if exists phone; -- superseded by parent_name
-- Phone numbers are unnecessary PII the app never actually uses for
-- anything (no calling/SMS feature).
alter table profiles drop column if exists father_phone;
alter table profiles drop column if exists mother_phone;

alter table profiles enable row level security;

drop policy if exists "users can view their own profile" on profiles;
create policy "users can view their own profile" on profiles
  for select using (auth.uid() = id);

drop policy if exists "users can update their own profile" on profiles;
create policy "users can update their own profile" on profiles
  for update using (auth.uid() = id);

drop policy if exists "users can insert their own profile" on profiles;
create policy "users can insert their own profile" on profiles
  for insert with check (auth.uid() = id);

-- =========================================================
-- 2. children (child data, optional)
-- =========================================================
create table if not exists children (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  birth_date date,
  gender text check (gender in ('L', 'P')),
  created_at timestamptz default now()
);

alter table children enable row level security;

drop policy if exists "users can only access their own children" on children;
create policy "users can only access their own children" on children
  for all using (auth.uid() = parent_id) with check (auth.uid() = parent_id);

-- =========================================================
-- 3. reminders
-- =========================================================
create table if not exists reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  child_id uuid references children(id) on delete set null,
  title text not null,
  note text,
  remind_at timestamptz not null,
  is_done boolean not null default false,
  created_at timestamptz default now()
);

alter table reminders enable row level security;

drop policy if exists "users can only access their own reminders" on reminders;
create policy "users can only access their own reminders" on reminders
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- =========================================================
-- 4. analysis_jobs (CORE of the Baby Translator feature)
-- =========================================================
do $$ begin
  create type analysis_status as enum ('pending', 'processing', 'completed', 'failed');
exception
  when duplicate_object then null;
end $$;

create table if not exists analysis_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  child_id uuid references children(id) on delete set null,
  audio_path text not null,          -- path in the cry-audio storage bucket
  source text not null default 'record', -- 'record' | 'upload'
  duration_seconds int,               -- actual recorded length (kept for analytics, not used for pricing)
  status analysis_status not null default 'pending',
  ai_provider text,                   -- filled in by the Edge Function, e.g. 'gemini'
  -- result shape: { causes: [{label, percentage}, ...4], tips: [...], reasoning: {frequency, pitch, duration, intensity, conclusion} }
  result jsonb,
  error_message text,
  credits_spent int not null default 1, -- how many AI Credits this job actually cost (0 if free trial)
  is_free_trial boolean not null default false, -- true if this used the one-time free trial instead of credits
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Safe to re-run even if this table already existed before these columns
-- were added (CREATE TABLE IF NOT EXISTS above won't retrofit them).
alter table analysis_jobs add column if not exists duration_seconds int;
alter table analysis_jobs add column if not exists credits_spent int not null default 1;
alter table analysis_jobs add column if not exists is_free_trial boolean not null default false;

alter table analysis_jobs enable row level security;

drop policy if exists "users can only view their own jobs" on analysis_jobs;
create policy "users can only view their own jobs" on analysis_jobs
  for select using (auth.uid() = user_id);

drop policy if exists "users can only insert their own jobs" on analysis_jobs;
create policy "users can only insert their own jobs" on analysis_jobs
  for insert with check (auth.uid() = user_id);
-- Status updates (pending -> processing -> completed/failed) are performed
-- by the Edge Function using the service role key, so RLS is automatically
-- "bypassed" for requests from the service role - no update policy is
-- needed for regular users.

-- Auto-update the updated_at column whenever a row changes
create or replace function set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_analysis_jobs_updated_at on analysis_jobs;
create trigger trg_analysis_jobs_updated_at
  before update on analysis_jobs
  for each row execute function set_updated_at();

-- =========================================================
-- 5. Enable Realtime for analysis_jobs
-- (used by AnalysisRepository.watchJob() in Flutter)
-- =========================================================
do $$
begin
  alter publication supabase_realtime add table analysis_jobs;
exception
  when duplicate_object then null; -- already added, nothing to do
end $$;

-- =========================================================
-- 6. Storage bucket for audio
-- =========================================================
insert into storage.buckets (id, name, public)
values ('cry-audio', 'cry-audio', false)
on conflict (id) do nothing;

-- A user can only upload/read files in their own folder
-- (the path is built as "{user_id}/xxx.ext" by StorageService in Flutter)
drop policy if exists "users can upload their own audio" on storage.objects;
create policy "users can upload their own audio"
  on storage.objects for insert
  with check (
    bucket_id = 'cry-audio'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "users can read their own audio" on storage.objects;
create policy "users can read their own audio"
  on storage.objects for select
  using (
    bucket_id = 'cry-audio'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- =========================================================
-- 7. AI Credits (Part 1 monetization via RevenueCat)
--
-- Consumable balance, shown in-app as "AI Credits". Purchases are granted
-- server-side only (via the revenuecat-webhook Edge Function using the
-- service role) - the client can never write to credit_wallets directly,
-- only spend from it through create_analysis_job() below. This keeps the
-- balance safe from client-side tampering.
-- =========================================================

create table if not exists credit_wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  balance integer not null default 0,
  -- null = hasn't used their one-time free trial recording yet.
  free_trial_used_at timestamptz,
  updated_at timestamptz not null default now()
);

alter table credit_wallets add column if not exists free_trial_used_at timestamptz;

alter table credit_wallets enable row level security;

drop policy if exists "users can view their own wallet" on credit_wallets;
create policy "users can view their own wallet" on credit_wallets
  for select using (auth.uid() = user_id);
-- Intentionally no insert/update policy for regular users - balance only
-- moves through the SECURITY DEFINER functions below.

create table if not exists credit_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  amount integer not null, -- positive = credited, negative = spent
  type text not null check (type in ('purchase', 'consume', 'refund', 'grant')),
  reference text, -- job id, RevenueCat transaction id, etc.
  created_at timestamptz not null default now()
);

alter table credit_transactions enable row level security;

drop policy if exists "users can view their own transactions" on credit_transactions;
create policy "users can view their own transactions" on credit_transactions
  for select using (auth.uid() = user_id);

create index if not exists idx_credit_transactions_user on credit_transactions(user_id);
create unique index if not exists idx_credit_transactions_purchase_ref
  on credit_transactions(reference) where type = 'purchase';

-- Give every new signup a few free credits to try the app without paying.
--
-- IMPORTANT: this runs as an AFTER INSERT trigger on auth.users, which
-- means Supabase Auth's signUp() call itself fails with a 500 ("Database
-- error saving new user") if this function raises - so it must NEVER
-- hard-fail. It's best-effort: if it can't grant the bonus for any reason,
-- it just logs a warning and lets the signup succeed anyway.
-- create_analysis_job() already self-heals a missing/zero-balance wallet
-- row, so a user just falls back to 0 starting credits (plus the free
-- trial) if this somehow doesn't go through.
create or replace function grant_signup_credits()
returns trigger as $$
begin
  insert into public.credit_wallets (user_id, balance) values (new.id, 3)
  on conflict (user_id) do nothing;
  insert into public.credit_transactions (user_id, amount, type, reference)
  values (new.id, 3, 'grant', 'signup_bonus');
  return new;
exception when others then
  raise warning 'grant_signup_credits failed for user %: %', new.id, sqlerrm;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists trg_grant_signup_credits on auth.users;
create trigger trg_grant_signup_credits
  after insert on auth.users
  for each row execute function grant_signup_credits();

-- =========================================================
-- App-wide dynamic settings (e.g. AI Credits pricing).
-- Editable straight from the Supabase Table Editor / SQL Editor - no app
-- redeploy needed to change pricing. Readable by anyone (nothing
-- sensitive in here), writable only via SQL Editor/dashboard (no RLS
-- insert/update policy for regular users).
-- =========================================================
create table if not exists app_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);

alter table app_settings enable row level security;

drop policy if exists "anyone can read app settings" on app_settings;
create policy "anyone can read app settings" on app_settings
  for select using (true);

-- Pricing config for AI Credits per Baby Translator analysis - confirmed
-- flat per-request (not per-second), but still kept in a table instead of
-- hardcoded in the app, so the cost can be tweaked any time directly in
-- Supabase (SQL Editor or Table Editor) with zero app/function redeploy.
insert into app_settings (key, value) values (
  'credit_pricing',
  '{"flat_cost": 1}'
) on conflict (key) do nothing;

create or replace function calculate_credit_cost()
returns int as $$
declare
  pricing jsonb;
begin
  select value into pricing from app_settings where key = 'credit_pricing';

  if pricing is null then
    return 1; -- safe fallback if the settings row is somehow missing
  end if;

  return coalesce((pricing->>'flat_cost')::int, 1);
end;
$$ language plpgsql stable;

-- =========================================================
-- Credit Packs - maps a RevenueCat/store product_id to how many AI
-- Credits it grants. Dynamic and editable straight from Supabase (Table
-- Editor or SQL Editor) - no redeploy needed to add a pack, retire one,
-- or change how many credits an existing product grants.
--
-- RevenueCat itself only ever tells us the product's NAME and PRICE
-- (via Purchases.getOfferings() in the Flutter app) - the credit amount
-- for a given product_id always comes from this table, both for display
-- (BuyCreditsScreen) and for actually granting credits
-- (revenuecat-webhook Edge Function), so the two can never drift apart.
--
-- `is_active` only controls whether a pack is still offered for NEW
-- purchases in the app - the webhook keeps honoring it for grants
-- regardless, so retiring a pack never breaks credit for someone who
-- already bought it.
-- =========================================================
create table if not exists credit_packs (
  product_id text primary key, -- must exactly match the RevenueCat/store product id
  credits int not null,
  is_active boolean not null default true,
  sort_order int not null default 0,
  -- Name/description shown in the app - optional. When set, these take
  -- priority over the store's own title/description, so copy can be
  -- edited here without needing a store resubmission. Price still always
  -- comes from the store - that part can't be overridden.
  name text,
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table credit_packs add column if not exists name text;
alter table credit_packs add column if not exists description text;

alter table credit_packs enable row level security;

drop policy if exists "anyone can read credit packs" on credit_packs;
create policy "anyone can read credit packs" on credit_packs
  for select using (true);

drop trigger if exists trg_credit_packs_updated_at on credit_packs;
create trigger trg_credit_packs_updated_at
  before update on credit_packs
  for each row execute function set_updated_at();

-- Example seed - REPLACE product_id with your actual App Store/Play
-- Console product ids before running this in production.
insert into credit_packs (product_id, credits, sort_order) values
  ('ai_credits_10', 10, 1),
  ('ai_credits_50', 55, 2),
  ('ai_credits_100', 120, 3)
on conflict (product_id) do nothing;

-- Recording length + free trial toggle - dynamic, editable in Supabase
-- directly (no app/function redeploy needed):
--
--   free_trial_enabled  -> turn the one-time free trial on/off entirely
--   free_trial_seconds  -> max recording length for the free trial (once
--                          per account, ever - tracked via
--                          credit_wallets.free_trial_used_at)
--   paid_max_seconds    -> max recording length once paying with AI Credits
insert into app_settings (key, value) values (
  'recording_limits',
  '{"free_trial_enabled": true, "free_trial_seconds": 5, "paid_max_seconds": 15}'
) on conflict (key) do nothing;

create or replace function get_recording_limits()
returns jsonb as $$
declare
  limits jsonb;
begin
  select value into limits from app_settings where key = 'recording_limits';
  if limits is null then
    return '{"free_trial_enabled": true, "free_trial_seconds": 5, "paid_max_seconds": 15}'::jsonb;
  end if;
  return limits;
end;
$$ language plpgsql stable;

-- Atomically: figure out if this is a free-trial recording or a paid one
-- -> check balance (if paid) -> deduct -> create the analysis job. All in
-- ONE transaction, so a job never gets created without credits actually
-- being spent (when paid), and credits never get spent without a job
-- actually existing.
create or replace function create_analysis_job(
  p_user_id uuid,
  p_child_id uuid,
  p_audio_path text,
  p_source text,
  p_duration_seconds int default null
)
returns analysis_jobs as $$
declare
  limits jsonb;
  free_trial_enabled boolean;
  free_trial_seconds int;
  paid_max_seconds int;
  effective_max_seconds int;
  wallet_free_trial_used timestamptz;
  current_balance int;
  cost int := 0;
  is_free_trial boolean := false;
  new_job analysis_jobs;
begin
  -- Even though this is SECURITY DEFINER (needed to bypass RLS on
  -- credit_wallets), a user can only ever spend from THEIR OWN wallet -
  -- never pass someone else's uid in and drain their balance.
  if p_user_id <> auth.uid() then
    raise exception 'FORBIDDEN';
  end if;

  -- Make sure a wallet row exists even if the signup trigger somehow
  -- didn't fire, so the logic below never has to special-case "no row".
  insert into credit_wallets (user_id, balance) values (p_user_id, 0)
  on conflict (user_id) do nothing;

  limits := get_recording_limits();
  free_trial_enabled := coalesce((limits->>'free_trial_enabled')::boolean, true);
  free_trial_seconds := coalesce((limits->>'free_trial_seconds')::int, 5);
  paid_max_seconds := coalesce((limits->>'paid_max_seconds')::int, 15);

  select free_trial_used_at into wallet_free_trial_used
  from credit_wallets where user_id = p_user_id for update;

  is_free_trial := free_trial_enabled and wallet_free_trial_used is null;
  effective_max_seconds := case
    when is_free_trial then free_trial_seconds
    else paid_max_seconds
  end;

  -- Enforce the SAME length cap for uploads as recordings already get from
  -- the timer in RecordScreen - otherwise someone could dodge both the
  -- recording limit AND the credit cost by just uploading a long file
  -- instead of recording. Unknown duration (null - e.g. a format the app
  -- couldn't probe) is let through, since we can't validate what we don't
  -- know; that's an accepted gap, not a silent bypass of a KNOWN violation.
  if p_duration_seconds is not null and p_duration_seconds > effective_max_seconds then
    raise exception 'RECORDING_TOO_LONG';
  end if;

  if is_free_trial then
    -- FREE TRIAL PATH: one-time only, no credits touched.
    cost := 0;

    update credit_wallets
    set free_trial_used_at = now(), updated_at = now()
    where user_id = p_user_id;
  else
    -- PAID PATH: normal credit spend.
    cost := calculate_credit_cost();

    select balance into current_balance
    from credit_wallets where user_id = p_user_id;

    if current_balance is null or current_balance < cost then
      raise exception 'INSUFFICIENT_CREDITS';
    end if;

    update credit_wallets
    set balance = balance - cost, updated_at = now()
    where user_id = p_user_id;
  end if;

  insert into analysis_jobs (
    user_id, child_id, audio_path, source, duration_seconds,
    status, credits_spent, is_free_trial
  )
  values (
    p_user_id, p_child_id, p_audio_path, p_source, p_duration_seconds,
    'pending', cost, is_free_trial
  )
  returning * into new_job;

  if not is_free_trial then
    insert into credit_transactions (user_id, amount, type, reference)
    values (p_user_id, -cost, 'consume', new_job.id::text);
  end if;

  return new_job;
end;
$$ language plpgsql security definer;

-- Refund the credits that were spent if the job ends up failing (called
-- by the analyze-cry Edge Function, service role only). Refunds whatever
-- `credits_spent` says was actually taken for THIS job (not just today's
-- `flat_cost`) - so if pricing changes between when the job was created
-- and when it fails, the refund still matches what was actually charged.
-- If the job was a free trial, also un-marks the trial as used, so a
-- failed free analysis doesn't burn the user's one-time freebie.
create or replace function refund_credit(p_user_id uuid, p_job_id uuid)
returns void as $$
declare
  spent int;
  was_free_trial boolean;
begin
  select credits_spent, is_free_trial into spent, was_free_trial
  from analysis_jobs where id = p_job_id;
  spent := coalesce(spent, 1);

  update credit_wallets
  set balance = balance + spent,
      free_trial_used_at = case when was_free_trial then null else free_trial_used_at end,
      updated_at = now()
  where user_id = p_user_id;

  insert into credit_transactions (user_id, amount, type, reference)
  values (p_user_id, spent, 'refund', p_job_id::text);
end;
$$ language plpgsql security definer;

-- Grant credits after a verified RevenueCat purchase (called ONLY by the
-- revenuecat-webhook Edge Function via service role).
create or replace function add_purchased_credits(
  p_user_id uuid, p_amount int, p_reference text
)
returns void as $$
begin
  insert into credit_wallets (user_id, balance) values (p_user_id, p_amount)
  on conflict (user_id) do update
    set balance = credit_wallets.balance + p_amount, updated_at = now();

  insert into credit_transactions (user_id, amount, type, reference)
  values (p_user_id, p_amount, 'purchase', p_reference);
end;
$$ language plpgsql security definer;

-- SECURITY: `add_purchased_credits` and `refund_credit` must ONLY be
-- callable by the Edge Functions (which use the service role key), never
-- directly by the Flutter app - otherwise a user could call
-- supabase.rpc('add_purchased_credits', ...) themselves and grant free
-- credits. Revoke the default execute grant and only allow service_role.
revoke execute on function add_purchased_credits(uuid, int, text) from public, authenticated, anon;
grant execute on function add_purchased_credits(uuid, int, text) to service_role;

revoke execute on function refund_credit(uuid, uuid) from public, authenticated, anon;
grant execute on function refund_credit(uuid, uuid) to service_role;

-- create_analysis_job IS meant to be called by the logged-in client - it
-- self-checks p_user_id = auth.uid() above, so this one stays open to
-- `authenticated`.

-- DEV/TESTING ONLY: lets the CURRENTLY LOGGED IN user top up their own
-- credits without going through RevenueCat, since IAP purchases can't be
-- tested from Flutter web. Unlike add_purchased_credits, this can only
-- ever affect the caller's own wallet (auth.uid()), never someone else's -
-- but it still means free unlimited credits for anyone with the app, so
-- DROP THIS FUNCTION (or gate it behind a feature flag) before shipping
-- to production.
--
-- p_as_purchase: when true, ALSO inserts a type='purchase' transaction
-- (instead of 'grant') - this is what CreditsRepository.watchHasPurchased()
-- checks for, so it flips the same "upgraded" flag a real RevenueCat
-- purchase would (permanently unlocking the blurred free-trial result /
-- hiding the Upgrade Now card). Lets you test that UI state without a
-- real sandbox purchase. Reference is randomized per call since there's a
-- unique index on (reference) where type='purchase' - a fixed string
-- would collide after the first dev "purchase".
drop function if exists dev_grant_credits(int);
create or replace function dev_grant_credits(p_amount int default 5, p_as_purchase boolean default false)
returns void as $$
begin
  insert into credit_wallets (user_id, balance) values (auth.uid(), p_amount)
  on conflict (user_id) do update
    set balance = credit_wallets.balance + p_amount, updated_at = now();

  if p_as_purchase then
    insert into credit_transactions (user_id, amount, type, reference)
    values (auth.uid(), p_amount, 'purchase', 'dev_purchase_' || gen_random_uuid()::text);
  else
    insert into credit_transactions (user_id, amount, type, reference)
    values (auth.uid(), p_amount, 'grant', 'dev_grant');
  end if;
end;
$$ language plpgsql security definer;

alter publication supabase_realtime add table credit_wallets;

-- Needed by CreditsRepository.watchHasPurchased() (Flutter) - checks live
-- for a 'purchase' row so a free-trial analysis result unlocks the moment
-- the RevenueCat webhook records the purchase, without needing a refresh.
do $$
begin
  alter publication supabase_realtime add table credit_transactions;
exception
  when duplicate_object then null; -- already added, nothing to do
end $$;

-- =========================================================
-- 8. legal_documents (Terms of Use & Privacy Policy)
--
-- Content lives here instead of as static text/assets in the Flutter app,
-- so copy can be edited straight from the Supabase Table Editor without
-- shipping an app update. Rendered in-app with an HTML viewer
-- (flutter_html) - see lib/screens/legal/legal_document_screen.dart.
-- =========================================================
create table if not exists legal_documents (
  id uuid primary key default gen_random_uuid(),
  -- 'terms_of_use' | 'privacy_policy' - add a value to the check
  -- constraint below if another document is needed later (e.g.
  -- 'cookie_policy').
  doc_type text not null unique check (doc_type in ('terms_of_use', 'privacy_policy')),
  title text not null,
  content_html text not null,
  version text not null default '1.0',
  updated_at timestamptz not null default now()
);

alter table legal_documents enable row level security;

-- Legal docs must be readable by anyone (even signed-out, e.g. if linked
-- from the register screen before an account exists) - so select is open.
drop policy if exists "anyone can read legal documents" on legal_documents;
create policy "anyone can read legal documents" on legal_documents
  for select using (true);

-- SENGAJA tidak ada policy insert/update/delete untuk role biasa (anon /
-- authenticated) - isi dokumen cuma bisa diubah lewat Supabase Dashboard
-- atau service role, supaya gak bisa dimanipulasi dari sisi client.

create or replace function set_updated_at_legal_documents()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_legal_documents_updated_at on legal_documents;
create trigger trg_legal_documents_updated_at
  before update on legal_documents
  for each row execute function set_updated_at_legal_documents();

-- Seed data - edit anytime straight via SQL Editor or Table Editor.
-- Uses dollar-quoting ($html$...$html$) so quotes inside the HTML don't
-- need escaping.
insert into legal_documents (doc_type, title, version, content_html)
values (
  'terms_of_use',
  'Terms of Use',
  '1.0',
  $html$
<h2>1. Acceptance of Terms</h2>
<p>By creating an account, opening, or using the <b>Baby Translator</b> app ("App", "Service"), you confirm that you have read, understood, and agree to be bound by these Terms of Use and our Privacy Policy. If you do not agree, please do not use the App.</p>
<p>The Service is provided by <b>[Developer / Business Entity Name]</b> ("we", "us", "Service Provider").</p>

<h2>2. About the Service</h2>
<p>Baby Translator lets you record or upload audio of a baby's cry, which is then analyzed using a third-party artificial intelligence (AI) model to estimate the likely cause of the cry (e.g. hunger, sleepiness, discomfort) along with general suggestions.</p>
<p>Analysis results are generated automatically by the AI system based on sound characteristics (pitch, intensity, duration, rhythm) and are an <b>estimate only</b>, not the result of a clinical examination.</p>

<h2>3. Eligibility &amp; User Accounts</h2>
<ul>
  <li>This App is intended for use by parents or guardians aged 18 years or older.</li>
  <li>Child data (name, date of birth, gender) entered into the App is provided voluntarily by the parent/guardian to create a helper profile, not a separate account belonging to the child.</li>
  <li>You are responsible for keeping your account credentials confidential and for all activity that occurs through your account.</li>
</ul>

<h2>4. Audio Recordings &amp; User Content</h2>
<p>When you record or upload audio of a baby's cry, you grant us a limited license to store, process, and transmit that audio to third-party AI providers solely to generate the analysis within the App. Audio content is stored in a private folder accessible only by your own account.</p>

<h2>5. AI Credits, Purchases &amp; Free Trial</h2>
<ul>
  <li>Every new account receives a number of free AI Credits upon first signing up.</li>
  <li>Additional credits can be purchased through Credit Packs processed via the App Store / Google Play.</li>
  <li>AI Credit purchases are consumable and generally <b>non-refundable</b>, except where otherwise required by law or app store policy.</li>
</ul>

<h2>6. Medical Disclaimer &amp; Limitation of Liability</h2>
<div style="background-color:#FDECEA;padding:12px;">
<p><b style="color:#E8615A;">Not a medical device.</b> Baby Translator does not diagnose, treat, or prevent any medical condition. If your baby cries persistently, appears unwell, or you feel concerned, <b>contact a doctor, midwife, or other qualified medical professional immediately.</b> In an emergency, contact your local emergency services.</p>
</div>
<p>To the extent permitted by applicable law, the Service is provided "as is" without warranties of any kind. We are not responsible for any loss arising from decisions made based on AI analysis results.</p>

<h2>7. Prohibited Conduct</h2>
<ul>
  <li>Uploading content that is unlawful or that violates the privacy of a third party.</li>
  <li>Attempting to access other users' data or interfering with system security.</li>
  <li>Misusing the AI Credits system, including payment fraud.</li>
</ul>

<h2>8. Intellectual Property</h2>
<p>All rights in the App, including code, design, and trademarks, belong to <b>[Developer / Business Entity Name]</b>.</p>

<h2>9. Account Termination</h2>
<p>You may stop using the App and request account deletion at any time. We reserve the right to suspend accounts that violate these Terms of Use.</p>

<h2>10. Changes to the Service &amp; These Terms</h2>
<p>We may update these Terms of Use from time to time. Material changes will be communicated within the App.</p>

<h2>11. Governing Law</h2>
<p>These Terms of Use are governed by the laws of the Republic of Indonesia.</p>

<h2>12. Contact</h2>
<p>Questions about these Terms of Use can be sent to <b>[support email]</b>.</p>
$html$
)
on conflict (doc_type) do update
  set title = excluded.title,
      content_html = excluded.content_html,
      version = excluded.version;

insert into legal_documents (doc_type, title, version, content_html)
values (
  'privacy_policy',
  'Privacy Policy',
  '1.0',
  $html$
<h2>1. Introduction</h2>
<p>This Privacy Policy explains how <b>[Developer / Business Entity Name]</b> ("we", "us") collects, uses, stores, and protects your data when you use the Baby Translator app.</p>

<h2>2. Data We Collect</h2>
<ul>
  <li><b>Account data</b> - email, display name, password (encrypted).</li>
  <li><b>Parent data</b> - father's/mother's name &amp; date of birth (optional, independent).</li>
  <li><b>Child data</b> - name, date of birth, gender (optional).</li>
  <li><b>Audio content</b> - recorded or uploaded baby cry audio.</li>
  <li><b>Analysis results</b> - estimated cry cause &amp; technical audio data.</li>
  <li><b>Credit &amp; transaction data</b> - AI Credits balance, purchase history.</li>
  <li><b>Reminders</b> - titles, notes, and times of reminders you create.</li>
</ul>

<h2>3. How We Use Your Data</h2>
<ul>
  <li>Running core features - processing audio recordings into AI analysis results.</li>
  <li>Personalization - showing your child's name, age, and relevant reminders.</li>
  <li>Managing your AI Credits balance and purchases.</li>
  <li>Security - detecting suspicious activity.</li>
</ul>

<h2>4. Sharing Data with Third Parties</h2>
<p>We do not sell your personal data. Data is shared, on a limited basis, with:</p>
<ul>
  <li><b>Supabase</b> - database, authentication, and audio file storage.</li>
  <li><b>Google Gemini API</b> - processes audio recordings for cry analysis.</li>
  <li><b>RevenueCat</b> - manages AI Credits purchases.</li>
  <li><b>App Store / Google Play</b> - processes payments.</li>
</ul>

<h2>5. Children's Data &amp; Privacy</h2>
<p>This App is not intended for direct use by children. Child data is entered only voluntarily by a parent/guardian to personalize features within the App.</p>

<h2>6. Data Storage &amp; Security</h2>
<ul>
  <li>Row Level Security (RLS) is enabled - each user can only access their own data.</li>
  <li>Audio files are stored in a private storage bucket, separated per account.</li>
  <li>Data connections are encrypted (HTTPS/TLS).</li>
</ul>

<h2>7. Data Retention</h2>
<p>Data is retained for as long as your account remains active. If your account is deleted, your personal data, child data, audio, and analysis history will be deleted within a reasonable period, except for data we are required to retain longer for legal obligations.</p>

<h2>8. Your Rights Over Your Data</h2>
<ul>
  <li>Access the personal data we store about you.</li>
  <li>Correct inaccurate data.</li>
  <li>Delete your account along with related data.</li>
  <li>Withdraw consent at any time.</li>
</ul>

<h2>9. International Data Transfers</h2>
<p>Our infrastructure providers (Supabase, Google Gemini, RevenueCat) may process data on servers located outside Indonesia, under adequate data protection standards.</p>

<h2>10. Changes to This Policy</h2>
<p>We may update this Privacy Policy from time to time. Material changes will be communicated within the App.</p>

<h2>11. Contact</h2>
<p>Questions about privacy can be sent to <b>[support email]</b>.</p>
$html$
)
on conflict (doc_type) do update
  set title = excluded.title,
      content_html = excluded.content_html,
      version = excluded.version;