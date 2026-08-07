import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sleep_model.dart';
import '../core/app_config.dart';

class SleepRepository {
  final SupabaseClient _supabaseClient;

  SleepRepository(this._supabaseClient);

  // Mengambil daftar riwayat tidur berdasarkan child_id
  Future<List<SleepModel>> getSleeps(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.sleepsTable) // Menggunakan nama tabel dari app_config.dart
          .select()
          .eq('child_id', childId)
          .order('start_time', ascending: false);

      return (response as List)
          .map((json) => SleepModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data sleep: $e');
    }
  }

  // Menambah data riwayat tidur baru
  Future<void> addSleep(SleepModel sleep) async {
    try {
      await _supabaseClient
          .from(AppConfig.sleepsTable)
          .insert(sleep.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data sleep: $e');
    }
  }

  // Menghapus data riwayat tidur berdasarkan ID
  Future<void> deleteSleep(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.sleepsTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data sleep: $e');
    }
  }
}