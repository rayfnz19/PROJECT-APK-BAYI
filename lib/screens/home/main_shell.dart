import 'select_child_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'home_screen.dart';
import '../translator/translator_hub_screen.dart';
import '../profile/profile_screen.dart';
import '../../providers/auth_providers.dart';
import '../../providers/navigation_providers.dart';
import '../../services/revenuecat_service.dart';
import '../../widgets/responsive_center.dart';
import '../growth/growth_development_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  bool _isLoadingChild = true;

  @override
  void initState() {
    super.initState();
    // Correlate RevenueCat's app_user_id with our Supabase user id, so the
    // revenuecat-webhook Edge Function credits the right wallet. No-op on
    // web/unsupported platforms (see RevenueCatService.isSupportedOnThisPlatform).
    final user = ref.read(currentUserProvider);
    if (user != null) {
      RevenueCatService.init(supabaseUserId: user.id);
    }
    _fetchActiveChild();
  }

  // Mengambil ID anak secara dinamis berdasarkan user yang sedang login
  Future<void> _fetchActiveChild() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('children')
            .select('id')
            .eq('parent_id', user.id)
            .limit(1);

        if ((response as List).isNotEmpty) {
          final id = response[0]['id'].toString();
          ref.read(activeChildIdProvider.notifier).update((state) => state ?? id);
          if (mounted) {
            setState(() {
              _isLoadingChild = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Error fetching active child: $e');
    }

    if (mounted) {
      setState(() {
        _isLoadingChild = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tampilkan loading sebentar saat mengambil UUID anak aktif dari database
    if (_isLoadingChild) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final childIdToUse = ref.watch(activeChildIdProvider) ?? '';
    final selectedIndex = ref.watch(mainShellTabIndexProvider);

    // Daftar tab menggunakan variabel dinamis agar tidak error UUID lagi
    final List<Widget> tabs = [
      const HomeScreen(),
      const TranslatorHubScreen(),
      const SelectChildScreen(),
      GrowthDevelopmentScreen(childId: childIdToUse),
      const ProfileScreen(),
    ];

    return Scaffold(
      // None of the 4 tabs have a text field directly on them, so this
      // shouldn't ever need to resize for a keyboard - explicitly opting
      // out guards against a stray leftover focus/inset (e.g. from web
      // autofill) squashing the body and pushing the nav bar up.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(index: selectedIndex, children: tabs),
      // Styling (colors, indicator, label/icon states) comes from
      // NavigationBarThemeData in AppTheme, so this stays declarative.
      //
      // The bar itself is wrapped in the same ResponsiveCenter used for
      // page content, so on wide screens (iPad/web) the destinations
      // stay grouped together instead of spreading edge-to-edge - the
      // white background still spans full width behind it.
      bottomNavigationBar: Container(
        color: Theme.of(context).navigationBarTheme.backgroundColor ?? Colors.white,
        child: SafeArea(
          top: false,
          child: ResponsiveCenter(
            maxWidth: 480,
            child: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => ref.read(mainShellTabIndexProvider.notifier).state = i,
              backgroundColor: Colors.transparent,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_rounded), 
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.mic_rounded),
                  label: 'Translator',
                ),
                // --- Menu Tracker baru di sebelah Profile sesuai arahan pembimbing ---
                NavigationDestination(
                  icon: Icon(Icons.analytics_rounded),
                  label: 'Tracker',
                ),
                NavigationDestination(
                  icon: Icon(Icons.trending_up_rounded),
                  label: 'Grow',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}