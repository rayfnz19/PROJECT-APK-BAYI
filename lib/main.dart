import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'core/router.dart';
import 'services/hive_service.dart';
import 'services/onboarding_sync.dart';


Future<void> main() async {
  // Everything below - including WidgetsFlutterBinding.ensureInitialized()
  // - must run inside the SAME zone as runApp(). Previously
  // ensureInitialized() ran in the root zone while runApp() ran inside
  // runZonedGuarded()'s child zone, which triggered Flutter's "Zone
  // mismatch" assertion at startup.
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Show build-time errors as a visible red screen with the message,
    // even in profile/release-ish conditions, instead of a blank white
    // screen with nothing in the logs. Debug-only so real users on
    // release builds still get a plain fallback UI, not a stack trace.
    ErrorWidget.builder = (FlutterErrorDetails details) {
      debugPrint('UI build error: ${details.exceptionAsString()}');
      if (!kDebugMode) {
        return const ColoredBox(
          color: Colors.white,
          child: Center(child: Text('Something went wrong.')),
        );
      }
      return Material(
        color: Colors.red.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Text(
              details.exceptionAsString(),
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
        ),
      );
    };

    // Catch anything that slips past Flutter's own error handling
    // (async errors outside of build, e.g. an unawaited/uncaught
    // Future rejection) so it lands in the log instead of vanishing.
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught async error: $error\n$stack');
      return true;
    };

    await HiveService.init();

    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );

    // Self-heal the local onboarding flag if there's already a
    // persisted session from a previous app run (see syncOnboardingFlagFromServer) -
    // the equivalent check for a fresh manual login lives in
    // LoginScreen._submit.
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      await syncOnboardingFlagFromServer(currentUser.id);
    }

    runApp(const ProviderScope(child: BabyTranslatorApp()));
  }, (error, stack) {
    debugPrint('Uncaught zone error: $error\n$stack');
  });
}

class BabyTranslatorApp extends StatelessWidget {
  const BabyTranslatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Baby Translator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}