import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'timeline_screen.dart';
import 'growth_tab_screen.dart';

class GrowthDevelopmentScreen extends ConsumerStatefulWidget {
  final String childId;
  final String childName;
  final int childAgeMonths;

  const GrowthDevelopmentScreen({
    super.key, 
    required this.childId,
    this.childName = 'Baby Luna',
    this.childAgeMonths = 6,
  });

  @override
  ConsumerState<GrowthDevelopmentScreen> createState() => _GrowthDevelopmentScreenState();
}

class _GrowthDevelopmentScreenState extends ConsumerState<GrowthDevelopmentScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tealColor = Colors.teal;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Atas
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal.shade50.withOpacity(0.6), Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.childName} - ${widget.childAgeMonths} MONTHS'.toUpperCase(),
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.teal.shade700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Growth & Development',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Track progress, milestones & activities',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),

            // Tab Bar Langsung di bawah Header (Filter ganda sudah dihapus dari sini)
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: tealColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: tealColor,
                indicatorWeight: 2.5,
                labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                unselectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.normal),
                tabs: const [
                  Tab(icon: Icon(Icons.calendar_today, size: 16), text: 'Timeline'),
                  Tab(icon: Icon(Icons.show_chart, size: 16), text: 'Growth'),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  TimelineScreen(childId: widget.childId),
                  GrowthTabScreen(childId: widget.childId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}