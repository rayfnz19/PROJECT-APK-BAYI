import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../core/app_config.dart';

/// Wraps the RevenueCat SDK for buying AI Credits packs (consumables).
///
/// IMPORTANT: `Purchases.logIn(supabaseUserId)` is what makes RevenueCat's
/// `app_user_id` match our own Supabase auth user id - that's how the
/// `revenuecat-webhook` Edge Function knows whose wallet to credit after a
/// purchase. Call `init()` right after the user logs in.
///
/// NOTE ON WEB: RevenueCat's mobile SDK doesn't sell products through a
/// browser the same way (that needs RevenueCat's separate Web Billing
/// product). So this whole purchase flow only works on a real iOS/Android
/// build - see BuyCreditsScreen for the web/dev fallback used for testing.
class RevenueCatService {
  static bool _initialized = false;

  // NOTE (temporary, while Android product/testing isn't set up yet):
  // restricted to iOS only for now, even though the RevenueCat Android
  // SDK itself would technically work. AppConfig.revenueCatApiKeyAndroid
  // is still a placeholder ('goog_YOUR_ANDROID_KEY'), so calling
  // Purchases.configure() on Android throws InvalidCredentialsError.
  // Flip this back to `(iOS || android)` once a real Android key is in
  // AppConfig.
  static bool get isSupportedOnThisPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> init({required String supabaseUserId}) async {
    if (!isSupportedOnThisPlatform || _initialized) return;

    final apiKey = defaultTargetPlatform == TargetPlatform.iOS
        ? AppConfig.revenueCatApiKeyIOS
        : AppConfig.revenueCatApiKeyAndroid;

    try {
      await Purchases.configure(PurchasesConfiguration(apiKey));
      await Purchases.logIn(supabaseUserId);
      _initialized = true;
    } catch (e) {
      // Never let a bad/placeholder API key (or any RevenueCat hiccup)
      // take down the app - purchases just won't work until this is
      // fixed, everything else keeps running.
      debugPrint('RevenueCatService.init failed (non-fatal): $e');
    }
  }

  static const String creditsOfferingId = 'ai_credits';

  static Future<Offerings?> getOfferings() async {
    if (!isSupportedOnThisPlatform) return null;
    return Purchases.getOfferings();
  }

  /// The "ai_credits" offering specifically, regardless of which offering
  /// is marked "Current" in the RevenueCat dashboard. Using `.current`
  /// meant purchases silently broke if someone forgot to flip the
  /// "Current" flag back after testing a different offering - fetching by
  /// identifier avoids that footgun entirely.
  static Offering? creditsOffering(Offerings offerings) =>
      offerings.all[creditsOfferingId];

  static Future<void> purchasePackage(Package package) async {
    await Purchases.purchasePackage(package);
    // We don't grant credits here on purpose - the balance only ever
    // updates via the revenuecat-webhook Edge Function once the purchase
    // is verified server-side. The UI just waits for the realtime update
    // on credit_wallets (see creditsBalanceProvider).
  }

  static Future<void> logOut() async {
    if (!isSupportedOnThisPlatform || !_initialized) return;
    try {
      await Purchases.logOut();
    } catch (_) {
      // Throws if already anonymous - safe to ignore.
    }
  }
}