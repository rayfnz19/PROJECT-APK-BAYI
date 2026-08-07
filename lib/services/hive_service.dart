import 'package:hive_flutter/hive_flutter.dart';
import '../core/app_config.dart';

/// Lightweight local cache - used so the child list & analysis history are
/// still readable even while offline. Everything is stored as a plain Map
/// (not a generated TypeAdapter) so build_runner isn't needed.
class HiveService {
  static late Box childrenBox;
  static late Box historyBox;
  static late Box metaBox;

  static Future<void> init() async {
    await Hive.initFlutter();
    childrenBox = await Hive.openBox(AppConfig.boxChildren);
    historyBox = await Hive.openBox(AppConfig.boxHistory);
    metaBox = await Hive.openBox(AppConfig.boxMeta);
  }

  // --- Onboarding-seen flag, per user id -----------------------------
  // Stored locally (device-based) rather than on the server: onboarding
  // is a "have I shown this on this device before" concern, not account
  // data, so a plain synchronous Hive read/write is enough - and being
  // synchronous is what lets GoRouter's `redirect` (which can't await)
  // decide whether to bounce a freshly-logged-in user to /onboarding.
  static const _onboardingPrefix = 'onboarding_done_';

  static bool isOnboardingDone(String userId) {
    return metaBox.get('$_onboardingPrefix$userId', defaultValue: false) as bool;
  }

  static Future<void> setOnboardingDone(String userId) {
    return metaBox.put('$_onboardingPrefix$userId', true);
  }
}
