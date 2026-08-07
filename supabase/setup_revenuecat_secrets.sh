#!/bin/sh
# setup_revenuecat_secrets.sh
#
# The RevenueCat product -> AI Credits mapping now lives in the
# `credit_packs` DB table (see supabase/upsert_credit_packs.sql), NOT a
# secret - so it's editable live in Supabase with zero redeploy. This
# script only sets the webhook's auth secret.
#
# Prereqs before running this:
#   1. Create the consumable products in App Store Connect AND Google Play
#      Console, using the SAME product id on both stores (e.g. ai_credits_10).
#   2. In the RevenueCat dashboard, attach those store products to
#      Offerings/Packages so they show up in `RevenueCatService.getOfferings()`.
#   3. Run supabase/upsert_credit_packs.sql (edit the product ids/credits
#      first) so the webhook - and BuyCreditsScreen's "X AI Credits" label -
#      know what each product id is worth.
#   4. RevenueCat dashboard > Project Settings > Integrations > Webhooks:
#        URL: <your deployed revenuecat-webhook function URL>
#        Authorization header value: same random string you set below as
#        REVENUECAT_WEBHOOK_SECRET.
#
# Run this from the project root (needs the Supabase CLI logged in and
# linked to your project: `supabase link`).

supabase secrets set REVENUECAT_WEBHOOK_SECRET="REPLACE_WITH_A_LONG_RANDOM_STRING"

# Redeploy so the function picks up the new secret:
supabase functions deploy revenuecat-webhook --no-verify-jwt

# Sanity check - lists secret NAMES only (values are never shown back):
supabase secrets list

