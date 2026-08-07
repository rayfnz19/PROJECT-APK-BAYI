import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/children_repository.dart';
import 'hive_service.dart';

/// The "onboarding seen" flag lives on-device (Hive), not on the server -
/// see HiveService. That's normally fine, but it means a fresh install, a
/// new device, a manual login on a device that's never seen this account,
/// or (very common while testing) a simulator that doesn't persist
/// storage between sessions, will all forget it even though the account
/// already has real data server-side.
///
/// Call this right after we know who's logged in - both at app startup
/// (an already-persisted session) and right after a fresh, manual login -
/// so the local flag can "self-heal" before the router's (synchronous)
/// redirect decides whether to show onboarding.
///
/// Best-effort and time-boxed: never let a slow/offline network hold up
/// login, and any failure just leaves the flag as-is (onboarding still
/// shows, which is the safe default - worst case the user just sees the
/// optional form again, nothing breaks).
Future<void> syncOnboardingFlagFromServer(String userId) async {
  if (HiveService.isOnboardingDone(userId)) return;
  try {
    final children = await ChildrenRepository(Supabase.instance.client)
        .getChildren(userId)
        .timeout(const Duration(seconds: 5));
    if (children.isNotEmpty) {
      await HiveService.setOnboardingDone(userId);
    }
  } catch (e) {
    debugPrint('Onboarding self-heal check failed (non-fatal): $e');
  }
}