import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/medication_repository.dart';
import '../models/medication_model.dart';
import 'app_providers.dart';

// 1. Provider untuk Repository Medication
final medicationRepositoryProvider = Provider<MedicationRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return MedicationRepository(client);
});

// 2. StateNotifier / AsyncNotifier untuk mengelola list data medication berdasarkan childId
final medicationListProvider = StateNotifierProvider.family<MedicationNotifier, AsyncValue<List<MedicationModel>>, String>((ref, childId) {
  final repository = ref.watch(medicationRepositoryProvider);
  return MedicationNotifier(repository, childId);
});

class MedicationNotifier extends StateNotifier<AsyncValue<List<MedicationModel>>> {
  final MedicationRepository _repository;
  final String _childId;

  MedicationNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadMedications();
  }

  // Mengambil data medication
  Future<void> loadMedications() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getMedications(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data medication baru
  Future<bool> addMedication(MedicationModel medication) async {
    try {
      await _repository.addMedication(medication);
      await loadMedications(); // Refresh data setelah berhasil ditambah
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data medication
  Future<bool> deleteMedication(String id) async {
    try {
      await _repository.deleteMedication(id);
      await loadMedications(); // Refresh data setelah dihapus
      return true;
    } catch (e) {
      return false;
    }
  }
}