import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/milestone_model.dart';

class MilestoneRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. Mengambil master milestone berdasarkan usia dari Supabase
  Future<List<MilestoneItem>> fetchMilestonesByAge(int ageYears, String childId) async {
    try {
      // Ambil master milestone berdasarkan usia
      final response = await _supabase
          .from('milestones')
          .select()
          .eq('target_age_years', ageYears);

      // Ambil juga status checklist (child_milestones) milik anak ini
      final List<dynamic> progressResponse = await _supabase
          .from('child_milestones')
          .select()
          .eq('child_id', childId);

      // Petakan status is_completed ke masing-masing milestone
      List<MilestoneItem> milestones = (response as List).map((json) {
        final item = MilestoneItem.fromJson(json);
        
        // Perbaikan: gunakan firstWhere dengan cast yang aman atau mencari elemen yang ada
        final progress = progressResponse.cast<Map<String, dynamic>>().firstWhere(
          (p) => p['milestone_id'].toString() == json['id'].toString(),
          orElse: () => <String, dynamic>{}, // Mengembalikan map kosong jika tidak ditemukan
        );

        // Jika map tidak kosong, berarti milestone tersebut sudah ada statusnya di database
        if (progress.isNotEmpty) {
          item.isCompleted = progress['is_completed'] ?? false;
        }
        
        return item;
      }).toList();

      return milestones;
    } catch (e) {
      print('Error fetching milestones: $e');
      return [];
    }
  }

  // 2. Fungsi saat checkbox dicentang/batal dicentang untuk menyimpan ke Supabase
  Future<void> toggleMilestoneStatus(String childId, int milestoneId, bool isCompleted) async {
    try {
      // Upsert: update jika sudah ada, insert jika belum ada
      // Pastikan di Supabase kolom (child_id, milestone_id) diset sebagai UNIQUE constraint
      await _supabase.from('child_milestones').upsert({
        'child_id': childId,
        'milestone_id': milestoneId,
        'is_completed': isCompleted,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'child_id, milestone_id'); 
    } catch (e) {
      print('Error updating milestone status: $e');
    }
  }
}