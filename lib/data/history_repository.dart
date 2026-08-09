import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/history_model.dart';

class HistoryRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<HistoryModel>> fetchAllLogs(String childId) async {
    List<HistoryModel> allLogs = [];

    try {
      // 1. Feeding Logs
      final feedingRes = await _supabase
          .from('feeding_logs')
          .select()
          .eq('child_id', childId);
      for (var item in feedingRes) {
        final timestampStr = item['logged_time'] ?? item['created_at'];
        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.feeding,
          title: 'Feeding',
          subtitle: '${item['amount_ml'] ?? 0} ml - ${item['feeding_type'] ?? ''}',
          timestamp: timestampStr != null ? DateTime.parse(timestampStr) : DateTime.now(),
        ));
      }

      // 2. Breastfeeding Logs
      final bfRes = await _supabase
          .from('breastfeeding_logs')
          .select()
          .eq('child_id', childId);
      for (var item in bfRes) {
        final timestampStr = item['logged_time'] ?? item['created_at'];
        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.breastfeeding,
          title: 'Breastfeeding',
          subtitle: '${item['duration_minutes'] ?? 0} mins - Side: ${item['side'] ?? 'both'}',
          timestamp: timestampStr != null ? DateTime.parse(timestampStr) : DateTime.now(),
        ));
      }

      // 3. Medication Logs
      final medRes = await _supabase
          .from('medication_logs')
          .select()
          .eq('child_id', childId);
      for (var item in medRes) {
        final timestampStr = item['logged_time'] ?? item['created_at'];
        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.medication,
          title: 'Medication',
          subtitle: '${item['medicine_name'] ?? ''} (${item['dosage'] ?? ''})',
          timestamp: timestampStr != null ? DateTime.parse(timestampStr) : DateTime.now(),
        ));
      }

      // 4. Diaper Logs
      final diaperRes = await _supabase
          .from('diaper_logs')
          .select()
          .eq('child_id', childId);
      for (var item in diaperRes) {
        final timestampStr = item['logged_time'];
        DateTime parsedTime = DateTime.now();
        if (timestampStr != null) {
          try {
            parsedTime = DateTime.parse(timestampStr);
          } catch (_) {}
        }
        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.diaper,
          title: 'Diaper',
          subtitle: 'Status: ${item['status'] ?? 'Changed'}',
          timestamp: parsedTime,
        ));
      }

      // 5. Sleep Logs (Sudah ditambah startTime & endTime)
      final sleepRes = await _supabase
          .from('sleep_logs')
          .select()
          .eq('child_id', childId);
      for (var item in sleepRes) {
        final startTimeStr = item['start_time'];
        final endTimeStr = item['end_time'];

        DateTime parsedStartTime = DateTime.now();
        if (startTimeStr != null) {
          try {
            parsedStartTime = DateTime.parse(startTimeStr);
          } catch (_) {}
        }

        DateTime? parsedEndTime;
        if (endTimeStr != null) {
          try {
            parsedEndTime = DateTime.parse(endTimeStr);
          } catch (_) {}
        }

        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.sleep,
          title: 'Sleep',
          subtitle: item['notes'] ?? 'Sleep session',
          timestamp: parsedStartTime,
          startTime: parsedStartTime,
          endTime: parsedEndTime,
        ));
      }

      // 6. Growth Logs
      final growthRes = await _supabase
          .from('growth_logs')
          .select()
          .eq('child_id', childId);
      for (var item in growthRes) {
        final dateStr = item['logged_date'];
        DateTime parsedTime = DateTime.now();
        if (dateStr != null) {
          try {
            parsedTime = DateTime.parse(dateStr);
          } catch (_) {}
        }
        allLogs.add(HistoryModel(
          id: item['id'].toString(),
          childId: childId,
          category: LogCategory.growth,
          title: 'Growth',
          subtitle: 'Weight: ${item['weight_kg'] ?? '-'} kg, Height: ${item['height_cm'] ?? '-'} cm',
          timestamp: parsedTime,
        ));
      }

      allLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      print('Error fetching history: $e');
    }

    return allLogs;
  }
}