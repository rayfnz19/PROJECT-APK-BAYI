import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/feeding_model.dart';
import '../core/app_config.dart';

class FeedingRepository {
  final SupabaseClient _supabaseClient;

  FeedingRepository(this._supabaseClient);

  // Mengambil daftar feeding berdasarkan child_id
  Future<List<FeedingModel>> getFeedings(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.feedingsTable) // Menggunakan nama tabel dari app_config.dart
          .select()
          .eq('child_id', childId)
          .order('start_time', ascending: false);

      return (response as List)
          .map((json) => FeedingModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data feeding: $e');
    }
  }

  // Menambah data feeding baru
  Future<void> addFeeding(FeedingModel feeding) async {
    try {
      await _supabaseClient
          .from(AppConfig.feedingsTable)
          .insert(feeding.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data feeding: $e');
    }
  }

  // Menghapus data feeding berdasarkan ID
  Future<void> deleteFeeding(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.feedingsTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data feeding: $e');
    }
  }
}