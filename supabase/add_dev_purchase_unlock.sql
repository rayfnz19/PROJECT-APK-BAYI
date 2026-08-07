-- add_dev_purchase_unlock.sql
--
-- Extends dev_grant_credits() so it can ALSO simulate a real purchase
-- (type='purchase' transaction), not just a plain credit top-up
-- (type='grant'). This is what CreditsRepository.watchHasPurchased() /
-- hasPurchasedCreditsProvider checks for - so this lets you test the
-- "already upgraded" UI state (blurred free-trial result unlocked,
-- Upgrade Now card hidden) without a real RevenueCat sandbox purchase.
--
-- Safe to run on an existing project: this replaces the dev_grant_credits
-- function only - no table data is touched. Already included going
-- forward in schema.sql too, so a fresh `supabase db reset` doesn't need
-- this separately.
--
-- Run this once in the Supabase SQL Editor.

-- The old function only had one arg (p_amount int). Postgres tells
-- functions apart by their argument TYPES, so just adding a second
-- parameter below would create a SECOND overload instead of replacing
-- the old one - and Supabase's RPC call (which only ever sends
-- p_amount) would then fail with "could not choose the best candidate
-- function" because both overloads match. Drop the old one explicitly
-- first so there's only ever one dev_grant_credits.
drop function if exists dev_grant_credits(int);

create or replace function dev_grant_credits(p_amount int default 5, p_as_purchase boolean default false)
returns void as $$
begin
  insert into credit_wallets (user_id, balance) values (auth.uid(), p_amount)
  on conflict (user_id) do update
    set balance = credit_wallets.balance + p_amount, updated_at = now();

  if p_as_purchase then
    -- Reference is randomized per call - there's a unique index on
    -- (reference) where type='purchase', so a fixed string would collide
    -- after the first dev "purchase" and every call after that would fail.
    insert into credit_transactions (user_id, amount, type, reference)
    values (auth.uid(), p_amount, 'purchase', 'dev_purchase_' || gen_random_uuid()::text);
  else
    insert into credit_transactions (user_id, amount, type, reference)
    values (auth.uid(), p_amount, 'grant', 'dev_grant');
  end if;
end;
$$ language plpgsql security definer;

-- Quick sanity check - should show the new 2-argument signature only.
select proname, pg_get_function_identity_arguments(oid) as args
from pg_proc
where proname = 'dev_grant_credits';
