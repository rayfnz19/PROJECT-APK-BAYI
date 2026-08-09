import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/breastfeeding_model.dart';
import '../core/app_config.dart';

class BreastfeedingRepository {
  final SupabaseClient _supabaseClient;

  BreastfeedingRepository(this._supabaseClient);

  // Mengambil daftar breastfeeding berdasarkan child_id
  Future<List<BreastfeedingModel>> getBreastfeedings(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.breastfeedingTable) // Pastikan AppConfig mendefinisikan breastfeedingTable
          .select()
          .eq('child_id', childId)
          .order('logged_time', ascending: false);

      return (response as List)
          .map((json) => BreastfeedingModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data breastfeeding: $e');
    }
  }

  // Menambah data breastfeeding baru
  Future<void> addBreastfeeding(BreastfeedingModel breastfeeding) async {
    try {
      await _supabaseClient
          .from(AppConfig.breastfeedingTable)
          .insert(breastfeeding.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data breastfeeding: $e');
    }
  }

  // Menghapus data breastfeeding berdasarkan ID
  Future<void> deleteBreastfeeding(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.breastfeedingTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data breastfeeding: $e');
    }
  }
}