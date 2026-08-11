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
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Show build-time errors as a visible red screen with the message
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
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught async error: $error\n$stack');
      return true;
    };

    await HiveService.init();

    // Inisialisasi Supabase menggunakan AppConfig yang sudah ada di import Anda
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );

    // Self-heal the local onboarding flag if there's already a persisted session
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      await syncOnboardingFlagFromServer(currentUser.id);
    }

    // Jalankan aplikasi utama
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
      darkTheme: AppTheme.light, // Memaksa tema gelap menjadi sama dengan tema terang
      themeMode: ThemeMode.light, // Mengunci mode aplikasi agar selalu Light Mode
      routerConfig: appRouter,
    );
  }
}