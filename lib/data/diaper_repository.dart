import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/diaper_model.dart';
import '../core/app_config.dart';

class DiaperRepository {
  final SupabaseClient _supabaseClient;

  DiaperRepository(this._supabaseClient);

  // Mengambil daftar riwayat popok berdasarkan child_id
  Future<List<DiaperModel>> getDiapers(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.diapersTable) // Menggunakan nama tabel dari app_config.dart
          .select()
          .eq('child_id', childId)
          .order('changed_at', ascending: false);

      return (response as List)
          .map((json) => DiaperModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data diaper: $e');
    }
  }

  // Menambah data riwayat popok baru
  Future<void> addDiaper(DiaperModel diaper) async {
    try {
      await _supabaseClient
          .from(AppConfig.diapersTable)
          .insert(diaper.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data diaper: $e');
    }
  }

  // Menghapus data riwayat popok berdasarkan ID
  Future<void> deleteDiaper(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.diapersTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data diaper: $e');
    }
  }
}