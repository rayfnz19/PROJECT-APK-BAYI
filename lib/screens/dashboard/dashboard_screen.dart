import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../feeding/feeding_screen.dart';
import '../diaper/diaper_screen.dart';
import '../sleep/sleep_screen.dart';
import '../growth/growth_screen.dart';
import '../breastfeeding/breastfeeding_screen.dart';
import '../medication/medication_screen.dart';
import '../../providers/history_provider.dart';

class DashboardScreen extends ConsumerWidget {
  final String childId;
  final String childName;

  const DashboardScreen({
    Key? key,
    required this.childId,
    required this.childName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard - $childName'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            // Menu Feeding
            _buildMenuCard(
              context,
              title: 'Feeding (Makan)',
              icon: Icons.restaurant,
              color: Colors.orange,
              onTap: () async {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FeedingScreen(childId: childId),
                  ),
                );
              },
            ),
            // Menu Diaper
            _buildMenuCard(
              context,
              title: 'Diaper (Popok)',
              icon: Icons.baby_changing_station,
              color: Colors.blue,
              onTap: () async {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DiaperScreen(childId: childId),
                  ),
                );
              },
            ),
            // Menu Sleep
            _buildMenuCard(
              context,
              title: 'Sleep (Tidur)',
              icon: Icons.bedtime,
              color: Colors.indigo,
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SleepScreen(childId: childId),
                  ),
                );

                // Jika data tidur berhasil disimpan, refresh history otomatis
                if (result == true) {
                  ref.invalidate(babyHistoryProvider(childId));
                }
              },
            ),
            // Menu Growth
            _buildMenuCard(
              context,
              title: 'Growth (Pertumbuhan)',
              icon: Icons.monitor_weight,
              color: Colors.green,
              onTap: () async {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GrowthScreen(childId: childId),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required Future<void> Function() onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () async {
          await onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}