// supabase/functions/revenuecat-webhook/index.ts
//
// Receives RevenueCat webhook events and grants AI Credits server-side once
// a consumable purchase is verified. Crediting is authoritative here only -
// the Flutter app can never write to credit_wallets directly, so a user
// can't just fake themselves credits by tampering with the client.
//
// How many credits a product grants comes from the `credit_packs` table
// (product_id -> credits), NOT a secret/env var - so it's editable live in
// Supabase without redeploying this function. RevenueCat only ever tells
// us the product id that was purchased; this function looks up what that
// product id is actually worth in AI Credits.
//
// Setup:
// 1. Deploy: `supabase functions deploy revenuecat-webhook --no-verify-jwt`
// 2. RevenueCat Dashboard > Project Settings > Integrations > Webhooks:
//    - URL: the deployed function URL
//    - Authorization header value: same string as REVENUECAT_WEBHOOK_SECRET below
// 3. Set the webhook secret:
//    supabase secrets set REVENUECAT_WEBHOOK_SECRET=some-long-random-string
// 4. Make sure every product id you sell has a matching row in
//    `credit_packs` (see supabase/schema.sql or update_app_settings.sql for
//    an example insert) - a purchase for an unmapped product id is
//    acknowledged (200) but skipped/not credited, so it doesn't retry forever.
//
// IMPORTANT: the Flutter app must call Purchases.logIn(supabaseUserId) after
// login (see RevenueCatService), so RevenueCat's app_user_id lines up with
// our Supabase auth user id - that's how this webhook knows whose wallet
// to credit.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const WEBHOOK_SECRET = Deno.env.get('REVENUECAT_WEBHOOK_SECRET') ?? '';

// RevenueCat event types that represent an actual completed consumable
// purchase. We deliberately ignore renewals/trials/cancellations/etc,
// since consumables (AI Credits packs) aren't subscriptions.
const CREDIT_GRANTING_EVENTS = ['NON_RENEWING_PURCHASE', 'INITIAL_PURCHASE'];

Deno.serve(async (req) => {
  const authHeader = req.headers.get('Authorization') ?? '';
  if (WEBHOOK_SECRET && authHeader !== `Bearer ${WEBHOOK_SECRET}`) {
    return new Response('Unauthorized', { status: 401 });
  }

  const body = await req.json();
  const event = body.event;
  if (!event) return new Response('No event in payload', { status: 400 });

  if (!CREDIT_GRANTING_EVENTS.includes(event.type)) {
    return new Response(JSON.stringify({ skipped: true, reason: event.type }));
  }

  const appUserId: string | undefined = event.app_user_id;
  const productId: string | undefined = event.product_id;
  const transactionId: string | undefined = event.id ?? event.transaction_id;

  if (!appUserId || !productId || !transactionId) {
    return new Response('Missing app_user_id/product_id/transaction id', {
      status: 400,
    });
  }

  const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

  // Credits granted for this product id come from the DB, not a secret -
  // this is the ONLY source of truth so the app's displayed credit count
  // and the amount actually granted can never drift apart.
  const { data: pack, error: packError } = await supabase
    .from('credit_packs')
    .select('credits')
    .eq('product_id', productId)
    .maybeSingle();

  if (packError) {
    return new Response(JSON.stringify({ error: packError.message }), { status: 500 });
  }

  const credits = pack?.credits;
  if (!credits) {
    return new Response(
      JSON.stringify({ skipped: true, reason: `unmapped product: ${productId}` }),
    );
  }

  // Idempotency: RevenueCat retries webhooks on non-2xx responses, and the
  // unique index on (reference) where type='purchase' also guards this at
  // the DB level - this check just avoids a noisy duplicate-key error.
  const { data: existing } = await supabase
    .from('credit_transactions')
    .select('id')
    .eq('reference', transactionId)
    .eq('type', 'purchase')
    .maybeSingle();

  if (existing) {
    return new Response(JSON.stringify({ skipped: true, reason: 'already processed' }));
  }

  const { error } = await supabase.rpc('add_purchased_credits', {
    p_user_id: appUserId,
    p_amount: credits,
    p_reference: transactionId,
  });

  if (error) {
    return new Response(JSON.stringify({ error: error.message }), { status: 500 });
  }

  return new Response(JSON.stringify({ success: true, credited: credits }));
});
