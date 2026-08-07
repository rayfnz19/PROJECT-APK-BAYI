import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/credits/buy_credits_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/legal/legal_document_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/profile/children_screen.dart';
import '../screens/profile/edit_parent_screen.dart';
import '../screens/profile/settings_screen.dart';
import '../screens/translator/analysis_result_screen.dart';
import '../screens/translator/history_screen.dart';
import '../screens/translator/record_screen.dart';
import '../screens/translator/upload_screen.dart';
import '../services/hive_service.dart';

/// Bridge so that GoRouter re-evaluates the redirect every time the
/// login status changes (login/logout), without needing Riverpod at the router layer.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier() {
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }
  late final StreamSubscription _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: _AuthRefreshNotifier(),
  redirect: (context, state) {
    final user = Supabase.instance.client.auth.currentUser;
    final loggedIn = user != null;
    final onAuthPage = state.matchedLocation == '/login' ||
        state.matchedLocation == '/register';
    // Legal docs stay readable even when signed out (e.g. linked from the
    // register screen before an account exists yet).
    final onLegalPage = state.matchedLocation.startsWith('/legal/');
    final onOnboardingPage = state.matchedLocation == '/onboarding';

    if (!loggedIn && !onAuthPage && !onLegalPage) return '/login';
    if (loggedIn && onAuthPage) return '/';

    // First time this account is seen on this device (right after
    // register, or after logging into a fresh install): show the
    // swipeable onboarding - optional name/child step included - before
    // landing on Home. Once finished/skipped it's marked done in Hive
    // (see HiveService.setOnboardingDone) and never shown again here.
    if (loggedIn && !onOnboardingPage && !onLegalPage) {
      final onboardingDone = HiveService.isOnboardingDone(user.id);
      if (!onboardingDone) return '/onboarding';
    }
    // Already finished onboarding but somehow navigated back to its
    // route (e.g. browser back button on web) - don't show it again.
    if (loggedIn && onOnboardingPage && HiveService.isOnboardingDone(user.id)) {
      return '/';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      // '/legal/terms_of_use' or '/legal/privacy_policy' - matches
      // AppConfig.docTypeTermsOfUse / docTypePrivacyPolicy.
      path: '/legal/:docType',
      builder: (context, state) => LegalDocumentScreen(
        initialDocType: state.pathParameters['docType']!,
      ),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(path: '/', builder: (context, state) => const MainShell()),
    GoRoute(
      path: '/credits',
      builder: (context, state) => const BuyCreditsScreen(),
    ),
    GoRoute(
      path: '/translator/record',
      builder: (context, state) => const RecordScreen(),
    ),
    GoRoute(
      path: '/translator/upload',
      builder: (context, state) => const UploadScreen(),
    ),
    GoRoute(
      path: '/translator/history',
      builder: (context, state) => const HistoryScreen(),
    ),
    GoRoute(
      // This route is what makes the analysis result "resumable": open this URL
      // at any time (from a notification, history, or browser reload), and this
      // screen will read the LATEST status from the server, not from local state.
      path: '/analysis/:jobId',
      builder: (context, state) => AnalysisResultScreen(
        jobId: state.pathParameters['jobId']!,
      ),
    ),
    GoRoute(
      path: '/profile/children',
      builder: (context, state) => const ChildrenScreen(),
    ),
    GoRoute(
      path: '/profile/parent',
      builder: (context, state) => const EditParentScreen(),
    ),
    GoRoute(
      path: '/profile/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);

/// Route to fall back to when there's nothing left to pop (see
/// [SafeNavigation.safePop] below) - MainShell at '/', same root every
/// bottom-nav tab already returns to.
const _fallbackRoute = '/';

extension SafeNavigation on BuildContext {
  /// Pops if there's a page to pop back to; otherwise `go()`s to
  /// [fallback] instead of doing nothing. Use this from every back
  /// button instead of `Navigator.pop`/`context.pop()` directly - see
  /// SafeBackButton/SafeAppBar in widgets/safe_app_bar.dart, which use
  /// this so a screen's back button never just silently disappears.
  ///
  /// Why this is needed: GoRouter's AppBar back button is only shown
  /// when `canPop()` is true, i.e. when there's actually a previous page
  /// in THIS navigator's stack. A screen reached directly - a deep link
  /// from a push notification (`/analysis/:jobId`), a browser refresh,
  /// or redirected here straight from '/login' - has an empty stack even
  /// though the user clearly expects a way back. safePop papers over
  /// that: pop when possible, otherwise go somewhere sane.
  void safePop({String fallback = _fallbackRoute}) {
    if (canPop()) {
      pop();
    } else {
      go(fallback);
    }
  }
}
