import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/reminder_model.dart';

class RemindersRepository {
  final SupabaseClient _client;
  RemindersRepository(this._client);

  Future<List<ReminderModel>> getTodayReminders(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final response = await _client
        .from(AppConfig.tableReminders)
        .select()
        .eq('user_id', userId)
        .gte('remind_at', startOfDay.toIso8601String())
        .lt('remind_at', endOfDay.toIso8601String())
        .order('remind_at');

    return (response as List)
        .map((e) => ReminderModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markDone(String id, bool done) async {
    await _client
        .from(AppConfig.tableReminders)
        .update({'is_done': done}).eq('id', id);
  }

  Future<void> addReminder({
    required String userId,
    String? childId,
    required String title,
    String? note,
    required DateTime remindAt,
  }) async {
    await _client.from(AppConfig.tableReminders).insert({
      'user_id': userId,
      'child_id': childId,
      'title': title,
      'note': note,
      'remind_at': remindAt.toIso8601String(),
    });
  }
}
