import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TimelineEvent {
  final String id;
  final String category; 
  final String title;
  final String subtitle;
  final String time;
  final DateTime createdAt;

  TimelineEvent({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.createdAt,
  });

  factory TimelineEvent.fromMap(Map<String, dynamic> map, String categoryType) {
    final dateStr = map['logged_time'] ?? 
                    map['start_time'] ?? 
                    map['created_at'] ?? 
                    map['timestamp'] ?? 
                    map['time'] ?? 
                    map['date'];
                    
    final endDateStr = map['end_time'];
                
    final DateTime dt = dateStr != null 
        ? _parseLocalDate(dateStr.toString()) 
        : DateTime.now();
    
    final String formattedTime = "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";

    String title = '$categoryType Log';
    String subtitle = map['notes'] ?? '';

    if (categoryType == 'Sleep') {
      title = 'Sleep';
      if (endDateStr != null) {
        final start = _parseLocalDate(dateStr.toString());
        final end = _parseLocalDate(endDateStr.toString());
        final diff = end.difference(start).inMinutes;
        subtitle = '$diff mins';
      }
    } else if (categoryType == 'Feeding') {
      title = map['feeding_type'] ?? 'Feeding';
      subtitle = (map['amount_ml'] != null ? '${map['amount_ml']} ml' : '');
    } else if (categoryType == 'Breastfeeding') {
      title = 'Breastfeeding';
      final duration = map['duration_minutes'] ?? map['duration'] ?? '';
      final side = map['side'] ?? '';
      subtitle = '${duration.toString()} mins${side.toString().isNotEmpty ? ' - Side: $side' : ''}';
    } else if (categoryType == 'Diaper') {
      title = 'Diaper (${map['condition'] ?? 'Wet/Dirty'})';
    } else if (categoryType == 'Medication') {
      title = map['medication_name'] ?? map['medicine_name'] ?? map['medicine'] ?? map['name'] ?? map['title'] ?? 'Medication';
      final dosage = map['dosage'] ?? map['amount'] ?? '';
      final notes = map['notes'] ?? '';
      
      if (dosage.toString().isNotEmpty && notes.isNotEmpty) {
        subtitle = '$dosage - $notes';
      } else {
        subtitle = dosage.isNotEmpty ? dosage.toString() : notes;
      }
    } else if (categoryType == 'Growth') {
      title = 'Growth Update';
      final w = map['weight_kg'] ?? map['weight'] ?? '0';
      final h = map['height_cm'] ?? map['height'] ?? '0';
      subtitle = 'Weight: $w kg, Height: $h cm';
    }

    return TimelineEvent(
      id: map['id']?.toString() ?? DateTime.now().toString(),
      category: categoryType,
      title: title,
      subtitle: subtitle,
      time: formattedTime,
      createdAt: dt,
    );
  }

  // Fungsi helper yang telah diperbaiki untuk mengunci waktu lokal murni tanpa geser tanggal
  static DateTime _parseLocalDate(String dateStr) {
    // Bersihkan string dari penanda zona waktu (Z atau offset +00:00)
    String cleanStr = dateStr;
    if (cleanStr.endsWith('Z')) {
      cleanStr = cleanStr.substring(0, cleanStr.length - 1);
    }
    final tzIndex = cleanStr.indexOf(RegExp(r'[+\-]\d{2}:?\d{2}$'));
    if (tzIndex != -1) {
      cleanStr = cleanStr.substring(0, tzIndex);
    }

    final parsed = DateTime.tryParse(cleanStr);
    if (parsed == null) return DateTime.now();
    
    // Paksa ambil angka tahun, bulan, hari, jam, menit persis seperti teks aslinya
    return DateTime(
      parsed.year, parsed.month, parsed.day,
      parsed.hour, parsed.minute, parsed.second,
      parsed.millisecond, parsed.microsecond,
    );
  }
}

// Parameter class untuk meneruskan filter tanggal ke provider
class TimelineFilterParams {
  final String childId;
  final String filterType; // 'Today', 'Yesterday', 'Last 7 days', 'Last 30 days', 'Custom range'
  final DateTime? fromDate;
  final DateTime? toDate;

  TimelineFilterParams({
    required this.childId,
    required this.filterType,
    this.fromDate,
    this.toDate,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineFilterParams &&
          runtimeType == other.runtimeType &&
          childId == other.childId &&
          filterType == other.filterType &&
          fromDate == other.fromDate &&
          toDate == other.toDate;

  @override
  int get hashCode => childId.hashCode ^ filterType.hashCode ^ fromDate.hashCode ^ toDate.hashCode;
}

class TimelineNotifier extends StateNotifier<AsyncValue<List<TimelineEvent>>> {
  final TimelineFilterParams params;
  final SupabaseClient _supabase = Supabase.instance.client;
  final List<RealtimeChannel> _channels = [];

  TimelineNotifier(this.params) : super(const AsyncValue.loading()) {
    fetchEvents();
    _setupRealtime();
  }

  void _setupRealtime() {
    final tables = [
      'feeding_logs', 'breastfeeding_logs', 'sleep_logs', 
      'diaper_logs', 'medication_logs', 'growth_logs'
    ];

    for (final table in tables) {
      final channel = _supabase
          .channel('public:$table:${params.childId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'child_id',
              value: params.childId,
            ),
            callback: (payload) {
              fetchEvents();
            },
          )
          .subscribe();
      _channels.add(channel);
    }
  }

  @override
  void dispose() {
    for (var channel in _channels) {
      _supabase.removeChannel(channel);
    }
    super.dispose();
  }

  Future<void> fetchEvents() async {
    state = const AsyncValue.loading();
    try {
      List<TimelineEvent> allEvents = [];

      DateTime? startDate;
      DateTime? endDate;
      final now = DateTime.now();

      if (params.filterType == 'Today') {
        startDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
        endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      } else if (params.filterType == 'Yesterday') {
        final yesterday = now.subtract(const Duration(days: 1));
        startDate = DateTime(yesterday.year, yesterday.month, yesterday.day, 0, 0, 0);
        endDate = DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59, 999);
      } else if (params.filterType == 'Last 7 days') {
        startDate = now.subtract(const Duration(days: 7));
        endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      } else if (params.filterType == 'Last 30 days') {
        startDate = now.subtract(const Duration(days: 30));
        endDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      } else if (params.filterType == 'Custom range') {
        if (params.fromDate != null) {
          startDate = DateTime(params.fromDate!.year, params.fromDate!.month, params.fromDate!.day);
        }
        if (params.toDate != null) {
          endDate = DateTime(params.toDate!.year, params.toDate!.month, params.toDate!.day, 23, 59, 59);
        }
      }

      Future<void> fetchTable(String tableName, String categoryName) async {
        try {
          var query = _supabase.from(tableName).select().eq('child_id', params.childId);
          
          final res = await query;
          
          if ((res as List).isNotEmpty) {
            for (var item in (res as List)) {
              final event = TimelineEvent.fromMap(item, categoryName);
              
              bool matchesDate = true;
              if (startDate != null && event.createdAt.isBefore(startDate)) {
                matchesDate = false;
              }
              if (endDate != null && event.createdAt.isAfter(endDate)) {
                matchesDate = false;
              }

              if (matchesDate) {
                allEvents.add(event);
              }
            }
          }
        } catch (e) {
          print('DEBUG: Error fetch $tableName: $e');
        }
      }

      await Future.wait([
        fetchTable('feeding_logs', 'Feeding'),
        fetchTable('breastfeeding_logs', 'Breastfeeding'),
        fetchTable('sleep_logs', 'Sleep'),
        fetchTable('diaper_logs', 'Diaper'),
        fetchTable('medication_logs', 'Medication'),
        fetchTable('growth_logs', 'Growth'),
      ]);

      allEvents.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      state = AsyncValue.data(allEvents);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final timelineProvider = StateNotifierProvider.family<TimelineNotifier, AsyncValue<List<TimelineEvent>>, TimelineFilterParams>(
  (ref, params) => TimelineNotifier(params),
);