import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/timeline_provider.dart'; // Pastikan file ini berisi model TimelineFilterParams
import 'feeding_screen.dart';
import 'diaper_screen.dart';
import 'sleep_screen.dart';
import 'growth_screen.dart';
import 'breastfeeding_screen.dart';
import 'medication_screen.dart';
import 'history_screen.dart';

class TrackerScreen extends ConsumerWidget {
  final String childId;

  const TrackerScreen({super.key, required this.childId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fungsi pembantu untuk memanggil invalidate dengan format yang benar
    void refreshTimeline() {
      ref.invalidate(timelineProvider(TimelineFilterParams(
        childId: childId,
        filterType: 'Today', // Sesuaikan dengan nilai default filter yang biasa digunakan
      )));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Baby Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoryScreen(childId: childId),
                ),
              );
            },
          ),
        ],
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: [
          _TrackerCard(
            title: 'Feeding',
            icon: Icons.local_drink_rounded,
            color: Colors.orange,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => FeedingScreen(childId: childId)),
              );
              refreshTimeline();
            },
          ),
          _TrackerCard(
            title: 'Breastfeeding',
            icon: Icons.child_care,
            color: const Color(0xFF9C27B0),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BreastfeedingScreen(childId: childId)),
              );
              refreshTimeline();
            },
          ),
          _TrackerCard(
            title: 'Medication',
            icon: Icons.medical_services,
            color: Colors.teal,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MedicationScreen(childId: childId)),
              );
              refreshTimeline();
            },
          ),
          _TrackerCard(
            title: 'Diaper',
            icon: Icons.baby_changing_station,
            color: Colors.amber,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DiaperScreen(childId: childId)),
              );
              refreshTimeline();
            },
          ),
          _TrackerCard(
            title: 'Sleep',
            icon: Icons.nightlight_round,
            color: Colors.purple,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SleepScreen(childId: childId)),
              );
              refreshTimeline();
            },
          ),
          _TrackerCard(
            title: 'Growth',
            icon: Icons.height,
            color: Colors.green,
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => GrowthScreen(childId: childId)),
              );
              if (result == true) {
                refreshTimeline();
                if (context.mounted) {
                  Navigator.pop(context, 'go_grow');
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

// _TrackerCard tetap sama seperti kode Anda sebelumnya
class _TrackerCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TrackerCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withValues(alpha: 0.2),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 14,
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