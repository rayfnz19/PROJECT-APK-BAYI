import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stimulation_model.dart';

class StimulationRepository {
  final _supabase = Supabase.instance.client;

  Future<List<StimulationItem>> fetchStimulationsByAge(int ageYears) async {
    try {
      final response = await _supabase
          .from('stimulations')
          .select()
          .eq('target_age_years', ageYears);

      return (response as List).map((json) => StimulationItem.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching stimulations: $e');
      return [];
    }
  }
}

final stimulationRepositoryProvider = Provider((ref) => StimulationRepository());

final selectedStimulationAgeProvider = StateProvider<int>((ref) => 1);

// Menggunakan FutureProvider dengan parameter int (usia)
final stimulationProvider = FutureProvider.family<List<StimulationItem>, int>((ref, ageYears) async {
  final repo = ref.watch(stimulationRepositoryProvider);
  return repo.fetchStimulationsByAge(ageYears);
});