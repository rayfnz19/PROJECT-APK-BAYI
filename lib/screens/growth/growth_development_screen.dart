import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'timeline_screen.dart';
import 'growth_tab_screen.dart';
import 'milestone_tab_screen.dart';
import 'stimulation_tab_screen.dart';
import '../../providers/navigation_providers.dart';

// Provider untuk mengambil data anak berdasarkan ID
final childDetailProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, childId) async {
  try {
    final response = await Supabase.instance.client
        .from('children')
        .select()
        .eq('id', childId)
        .maybeSingle();
    return response;
  } catch (e) {
    return null;
  }
});

class GrowthDevelopmentScreen extends ConsumerStatefulWidget {
  final String childId;

  const GrowthDevelopmentScreen({
    super.key, 
    required this.childId,
  });

  @override
  ConsumerState<GrowthDevelopmentScreen> createState() => _GrowthDevelopmentScreenState();
}

class _GrowthDevelopmentScreenState extends ConsumerState<GrowthDevelopmentScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Daftar warna sesuai permintaan per tab index
  // 0: Timeline (Ungu), 1: Growth (Hijau/Teal), 2: Milestone (Oranye), 3: Stimulation (Biru Muda)
  final List<Color> _tabColors = [
    Colors.purple,
    Colors.teal,
    Colors.orange,
    Colors.lightBlue,
  ];

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(growthSubTabIndexProvider);
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: initialIndex >= 0 && initialIndex < 4 ? initialIndex : 0,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _currentIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _calculateAgeInMonths(String? birthDateStr) {
    if (birthDateStr == null) return 6;
    try {
      final birthDate = DateTime.parse(birthDateStr);
      final today = DateTime.now();
      int months = (today.year - birthDate.year) * 12 + today.month - birthDate.month;
      return months < 0 ? 0 : months;
    } catch (e) {
      return 6;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(growthSubTabIndexProvider, (previous, next) {
      if (next != _tabController.index && next >= 0 && next < 4) {
        _tabController.animateTo(next);
      }
    });
    final currentColor = _tabColors[_currentIndex];
    final childAsync = ref.watch(childDetailProvider(widget.childId));

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: childAsync.when(
          data: (childData) {
            final childName = childData?['name'] ?? 'Mia';
            final birthDateStr = childData?['birth_date'] ?? childData?['date_of_birth'];
            final ageMonths = _calculateAgeInMonths(birthDateStr);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Dinamis Mengikuti Warna Tab Aktif
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [currentColor.withValues(alpha: 0.15), Colors.white],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$childName - $ageMonths MONTHS'.toUpperCase(),
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: currentColor),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Growth & Development',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Track progress, milestones & activities',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                // Tab Bar dengan Warna Dinamis
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: currentColor,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: currentColor,
                    indicatorWeight: 2.5,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                    labelStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.normal),
                    tabs: const [
                      Tab(icon: Icon(Icons.calendar_today, size: 14), text: 'Timeline'),
                      Tab(icon: Icon(Icons.show_chart, size: 14), text: 'Growth'),
                      Tab(icon: Icon(Icons.emoji_events, size: 14), text: 'Milestone'),
                      Tab(icon: Icon(Icons.lightbulb_outline, size: 14), text: 'Stimulation'),
                    ],
                  ),
                ),
                // Tab Bar View
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      TimelineScreen(childId: widget.childId),
                      GrowthTabScreen(childId: widget.childId),
                      MilestoneTabScreen(childId: widget.childId),
                      StimulationTabScreen(childId: widget.childId),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: Colors.teal)),
          error: (err, stack) => Center(child: Text('Error memuat data anak: $err')),
        ),
      ),
    );
  }
}