import 'package:flutter/material.dart';

enum LogCategory { all, feeding, breastfeeding, medication, diaper, sleep, growth }

class HistoryModel {
  final String id;
  final String childId;
  final LogCategory category;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final DateTime? startTime; // Wajib ada untuk Sleep
  final DateTime? endTime;   // Wajib ada untuk Sleep

  HistoryModel({
    required this.id,
    required this.childId,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    this.startTime,
    this.endTime,
  });

  Color get color {
    switch (category) {
      case LogCategory.feeding:
        return Colors.orange;
      case LogCategory.breastfeeding:
        return Colors.purple;
      case LogCategory.medication:
        return Colors.teal;
      case LogCategory.diaper:
        return Colors.amber;
      case LogCategory.sleep:
        return Colors.indigo;
      case LogCategory.growth:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData get icon {
    switch (category) {
      case LogCategory.feeding:
        return Icons.local_drink_rounded;
      case LogCategory.breastfeeding:
        return Icons.child_care;
      case LogCategory.medication:
        return Icons.medical_services_rounded;
      case LogCategory.diaper:
        return Icons.baby_changing_station;
      case LogCategory.sleep:
        return Icons.nightlight_round;
      case LogCategory.growth:
        return Icons.height;
      default:
        return Icons.note;
    }
  }
}