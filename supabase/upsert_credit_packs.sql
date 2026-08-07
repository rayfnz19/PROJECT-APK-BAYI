-- upsert_credit_packs.sql
--
-- Run this in the Supabase SQL Editor to add a new credit pack or change
-- how many AI Credits an existing one grants. Takes effect immediately -
-- both the revenuecat-webhook Edge Function (crediting) and
-- BuyCreditsScreen (the "X AI Credits" label) read this table live, no
-- redeploy needed.
--
-- `product_id` MUST exactly match the product id you created in App Store
-- Connect / Google Play Console and attached to a Package in RevenueCat -
-- that's the only thing tying the three together.
--
-- Set `is_active = false` (see the retire example below) to stop offering
-- a pack for NEW purchases without breaking credit grants for anyone who
-- already bought it.

insert into credit_packs (product_id, credits, sort_order) values
  ('ai_credits_10', 10, 1),
  ('ai_credits_50', 55, 2),
  ('ai_credits_100', 120, 3)
on conflict (product_id) do update
set credits = excluded.credits,
    sort_order = excluded.sort_order,
    updated_at = now();

-- Example: retire a pack without touching its existing credit grants
-- update credit_packs set is_active = false where product_id = 'ai_credits_10';

-- Sanity check - see what's actually live right now
select product_id, credits, is_active, sort_order, updated_at
from credit_packs
order by sort_order;
