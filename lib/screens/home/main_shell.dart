import 'select_child_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'home_screen.dart';
import '../translator/translator_hub_screen.dart';
import '../tracker/tracker_screen.dart'; 
import '../profile/profile_screen.dart';
import '../../providers/auth_providers.dart';
import '../../services/revenuecat_service.dart';
import '../../widgets/responsive_center.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  final List<Widget> _tabs = [
    const HomeScreen(),
    const TranslatorHubScreen(),
    const SelectChildScreen(),
    const ProfileScreen(),
  ];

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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // None of the 4 tabs have a text field directly on them, so this
      // shouldn't ever need to resize for a keyboard - explicitly opting
      // out guards against a stray leftover focus/inset (e.g. from web
      // autofill) squashing the body and pushing the nav bar up.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(index: _index, children: _tabs),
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
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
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