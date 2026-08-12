import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stimulation_model.dart';

class StimulationRepository {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Mengambil master stimulasi berdasarkan usia dari Supabase
  Future<List<StimulationItem>> fetchStimulationsByAge(int ageYears, String childId) async {
    try {
      final response = await _supabase
          .from('stimulations')
          .select()
          .eq('target_age_years', ageYears);

      final List<dynamic> progressResponse = await _supabase
          .from('child_stimulations')
          .select()
          .eq('child_id', childId);

      List<StimulationItem> stimulations = (response as List).map((json) {
        final item = StimulationItem.fromJson(json);
        
        final progress = progressResponse.cast<Map<String, dynamic>>().firstWhere(
          (p) => p['stimulation_id'].toString() == json['id'].toString(),
          orElse: () => <String, dynamic>{},
        );

        if (progress.isNotEmpty) {
          item.isCompleted = progress['is_completed'] ?? false;
        }
        return item;
      }).toList();

      return stimulations;
    } catch (e) {
      print('Error fetching stimulations: $e');
      return [];
    }
  }

  // Menyimpan status centang aktivitas stimulasi ke Supabase
  Future<void> toggleStimulationStatus(String childId, int stimulationId, bool isCompleted) async {
    try {
      await _supabase.from('child_stimulations').upsert({
        'child_id': childId,
        'stimulation_id': stimulationId,
        'is_completed': isCompleted,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'child_id, stimulation_id');
    } catch (e) {
      print('Error updating stimulation status: $e');
    }
  }
}