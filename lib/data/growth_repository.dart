import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/growth_model.dart';
import '../core/app_config.dart';

class GrowthRepository {
  final SupabaseClient _supabaseClient;

  GrowthRepository(this._supabaseClient);

  // Mengambil daftar riwayat pertumbuhan berdasarkan child_id
  Future<List<GrowthModel>> getGrowths(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.growthTable) // Menggunakan nama tabel dari app_config.dart
          .select()
          .eq('child_id', childId)
          .order('measured_at', ascending: false);

      return (response as List)
          .map((json) => GrowthModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data growth: $e');
    }
  }

  // Menambah data riwayat pertumbuhan baru
  Future<void> addGrowth(GrowthModel growth) async {
    try {
      await _supabaseClient
          .from(AppConfig.growthTable)
          .insert(growth.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data growth: $e');
    }
  }

  // Menghapus data riwayat pertumbuhan berdasarkan ID
  Future<void> deleteGrowth(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.growthTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data growth: $e');
    }
  }
}