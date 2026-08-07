import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/credit_pack.dart';
import '../models/recording_limits.dart';

class CreditsRepository {
  final SupabaseClient _client;
  CreditsRepository(this._client);

  /// Realtime stream of the user's AI Credits balance. Emits 0 if the
  /// wallet row doesn't exist yet (shouldn't normally happen - it's
  /// created by the signup trigger - but we don't want the UI stuck
  /// loading forever if it's missing for some reason).
  Stream<int> watchBalance(String userId) {
    return _client
        .from(AppConfig.tableCreditWallets)
        .stream(primaryKey: ['user_id'])
        .eq('user_id', userId)
        .map((rows) => rows.isEmpty ? 0 : (rows.first['balance'] as int? ?? 0));
  }

  /// Realtime: whether this user has EVER completed an AI Credits purchase
  /// (i.e. a `credit_transactions` row with type = 'purchase'). Unlike the
  /// balance, this stays true forever even if they later spend it all back
  /// to 0 - it's what unlocks the blurred free-trial result permanently
  /// once someone upgrades, instead of re-locking it later.
  Stream<bool> watchHasPurchased(String userId) {
    return _client
        .from(AppConfig.tableCreditTransactions)
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((rows) => rows.any((row) => row['type'] == 'purchase'));
  }

  Future<int> getBalanceOnce(String userId) async {
    final response = await _client
        .from(AppConfig.tableCreditWallets)
        .select('balance')
        .eq('user_id', userId)
        .maybeSingle();
    return (response?['balance'] as int?) ?? 0;
  }

  /// Reads the `recording_limits` row from app_settings (free trial on/off,
  /// free trial length, paid recording length) - all editable directly in
  /// Supabase, no app update needed.
  Future<RecordingLimits> getRecordingLimits() async {
    final response = await _client
        .from('app_settings')
        .select('value')
        .eq('key', 'recording_limits')
        .maybeSingle();

    final value = response?['value'];
    if (value is! Map) return RecordingLimits.fallback;
    return RecordingLimits.fromMap(Map<String, dynamic>.from(value));
  }

  /// Whether this user has already used their one-time free trial
  /// recording (ever - not per day/month).
  Future<bool> hasUsedFreeTrial(String userId) async {
    final response = await _client
        .from(AppConfig.tableCreditWallets)
        .select('free_trial_used_at')
        .eq('user_id', userId)
        .maybeSingle();
    return response?['free_trial_used_at'] != null;
  }

  /// Combines the two calls above into what RecordScreen actually needs:
  /// how many seconds this user gets for their NEXT recording, and whether
  /// it'll be free or spend an AI Credit.
  Future<RecordingSession> getRecordingSession(String userId) async {
    final limits = await getRecordingLimits();
    final usedTrial = await hasUsedFreeTrial(userId);
    final eligibleForTrial = limits.freeTrialEnabled && !usedTrial;

    return RecordingSession(
      maxSeconds: eligibleForTrial ? limits.freeTrialSeconds : limits.paidMaxSeconds,
      isFreeTrial: eligibleForTrial,
    );
  }

  /// Reads the `credit_packs` table - how many AI Credits each store
  /// product grants, and whether it should still be shown for new
  /// purchases (`is_active`). This is the DB-editable counterpart to
  /// RevenueCat's own name/description/price for the same product id
  /// (see BuyCreditsScreen, which joins the two by product_id).
  Future<List<CreditPack>> getCreditPacks() async {
    final response = await _client
        .from('credit_packs')
        .select()
        .eq('is_active', true)
        .order('sort_order');

    return (response as List)
        .map((row) => CreditPack.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  /// Dev/testing only - lets you top up YOUR OWN credits without going
  /// through RevenueCat, since IAP can't be tested from Flutter web. Only
  /// ever affects the caller's own wallet (enforced server-side via
  /// auth.uid() in the `dev_grant_credits` function). Gated behind
  /// kDebugMode in the UI (see BuyCreditsScreen) - and remember to drop
  /// this DB function before shipping to production.
  ///
  /// [asPurchase]: when true, the new `credit_transactions` row is
  /// type='purchase' instead of 'grant' - i.e. it also flips
  /// watchHasPurchased() to true, the same way a real purchase would, so
  /// you can test the "already upgraded" UI (unlocked free-trial result,
  /// no more Upgrade Now card) without a real sandbox purchase.
  Future<void> grantDevCredits(int amount, {bool asPurchase = false}) async {
    await _client.rpc('dev_grant_credits', params: {
      'p_amount': amount,
      'p_as_purchase': asPurchase,
    });
  }
}
