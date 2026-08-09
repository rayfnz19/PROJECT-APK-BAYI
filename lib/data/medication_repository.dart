import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/medication_model.dart';
import '../core/app_config.dart';

class MedicationRepository {
  final SupabaseClient _supabaseClient;

  MedicationRepository(this._supabaseClient);

  // Mengambil daftar medication berdasarkan child_id
  Future<List<MedicationModel>> getMedications(String childId) async {
    try {
      final response = await _supabaseClient
          .from(AppConfig.medicationTable) // Pastikan AppConfig mendefinisikan medicationTable
          .select()
          .eq('child_id', childId)
          .order('logged_time', ascending: false);

      return (response as List)
          .map((json) => MedicationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat data medication: $e');
    }
  }

  // Menambah data medication baru
  Future<void> addMedication(MedicationModel medication) async {
    try {
      await _supabaseClient
          .from(AppConfig.medicationTable)
          .insert(medication.toJson());
    } catch (e) {
      throw Exception('Gagal menambah data medication: $e');
    }
  }

  // Menghapus data medication berdasarkan ID
  Future<void> deleteMedication(String id) async {
    try {
      await _supabaseClient
          .from(AppConfig.medicationTable)
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus data medication: $e');
    }
  }
}