-- fix_signup_trigger.sql
--
-- Fixes: "AuthRetryableFetchException ... Database error saving new user"
-- (500) when registering a new account.
--
-- Root cause: grant_signup_credits() runs as an AFTER INSERT trigger on
-- auth.users. If it raises for ANY reason, Supabase Auth's signUp() call
-- itself fails - the entire user creation gets rolled back, and the
-- client sees a generic 500. Two things made it fragile:
--   1. It referenced `credit_wallets`/`credit_transactions` without a
--      schema prefix, and a trigger fired from auth.users' context isn't
--      guaranteed to have `public` on its search_path.
--   2. It had no exception handling, so ANY failure (even an unrelated
--      one) blocked signup entirely - it should just be best-effort.
--
-- Run this once in the Supabase SQL Editor. It's already included going
-- forward in schema.sql too, so a fresh `supabase db reset` / full re-run
-- doesn't need this separately.

create or replace function grant_signup_credits()
returns trigger as $$
begin
  insert into public.credit_wallets (user_id, balance) values (new.id, 3)
  on conflict (user_id) do nothing;
  insert into public.credit_transactions (user_id, amount, type, reference)
  values (new.id, 3, 'grant', 'signup_bonus');
  return new;
exception when others then
  -- Never let this block signup - create_analysis_job() self-heals a
  -- missing wallet row anyway, so worst case a user just starts at 0
  -- bonus credits instead of 3.
  raise warning 'grant_signup_credits failed for user %: %', new.id, sqlerrm;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

-- Trigger itself doesn't need to change, but re-creating it is harmless
-- and confirms it's actually attached.
drop trigger if exists trg_grant_signup_credits on auth.users;
create trigger trg_grant_signup_credits
  after insert on auth.users
  for each row execute function grant_signup_credits();

-- Optional sanity check: any auth.users rows that ended up WITHOUT a
-- wallet (e.g. from a previous failed/partial signup attempt while this
-- bug was live). create_analysis_job() would self-heal these lazily on
-- first use anyway, but you can backfill them now if you want:
--
-- insert into credit_wallets (user_id, balance)
-- select u.id, 3
-- from auth.users u
-- left join credit_wallets w on w.user_id = u.id
-- where w.user_id is null
-- on conflict (user_id) do nothing;
