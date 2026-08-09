import 'package:flutter/material.dart';
import 'feeding_screen.dart';
import 'diaper_screen.dart';
import 'sleep_screen.dart';
import 'growth_screen.dart';
import 'breastfeeding_screen.dart';
import 'medication_screen.dart';
import 'history_screen.dart';

class TrackerScreen extends StatelessWidget {
  final String childId;

  const TrackerScreen({super.key, required this.childId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Baby Tracker'),
        actions: [
          // Tombol History di AppBar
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
            icon: Icons.local_drink_rounded, // Botol Susu
            color: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FeedingScreen(childId: childId)),
            ),
          ),
          _TrackerCard(
            title: 'Breastfeeding',
            icon: Icons.child_care,
            color: const Color(0xFF9C27B0),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BreastfeedingScreen(childId: childId)),
            ),
          ),
          _TrackerCard(
            title: 'Medication',
            icon: Icons.medical_services,
            color: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => MedicationScreen(childId: childId)),
            ),
          ),
          _TrackerCard(
            title: 'Diaper',
            icon: Icons.baby_changing_station, // Popok
            color: Colors.amber,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DiaperScreen(childId: childId)),
            ),
          ),
          _TrackerCard(
            title: 'Sleep',
            icon: Icons.nightlight_round, // Bulan Sabit
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SleepScreen(childId: childId)),
            ),
          ),
          _TrackerCard(
            title: 'Growth',
            icon: Icons.height, // Pengukuran / Pertumbuhan
            color: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GrowthScreen(childId: childId)),
            ),
          ),
        ],
      ),
    );
  }
}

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
                radius: 26, // Disesuaikan sedikit dari 30 agar lebih hemat ruang vertikal
                backgroundColor: color.withOpacity(0.2),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(height: 8), // Mengurangi jarak dari 12 ke 8
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 14, // Disesuaikan dari 16 ke 14 agar teks panjang muat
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