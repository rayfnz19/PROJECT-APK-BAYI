import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/breastfeeding_repository.dart';
import '../models/breastfeeding_model.dart';
import 'app_providers.dart';

// 1. Provider untuk Repository Breastfeeding
final breastfeedingRepositoryProvider = Provider<BreastfeedingRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return BreastfeedingRepository(client);
});

// 2. StateNotifier / AsyncNotifier untuk mengelola list data breastfeeding berdasarkan childId
final breastfeedingListProvider = StateNotifierProvider.family<BreastfeedingNotifier, AsyncValue<List<BreastfeedingModel>>, String>((ref, childId) {
  final repository = ref.watch(breastfeedingRepositoryProvider);
  return BreastfeedingNotifier(repository, childId);
});

class BreastfeedingNotifier extends StateNotifier<AsyncValue<List<BreastfeedingModel>>> {
  final BreastfeedingRepository _repository;
  final String _childId;

  BreastfeedingNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadBreastfeedings();
  }

  // Mengambil data breastfeeding
  Future<void> loadBreastfeedings() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getBreastfeedings(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data breastfeeding baru
  Future<bool> addBreastfeeding(BreastfeedingModel breastfeeding) async {
    try {
      await _repository.addBreastfeeding(breastfeeding);
      await loadBreastfeedings(); // Refresh data setelah berhasil ditambah
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data breastfeeding
  Future<bool> deleteBreastfeeding(String id) async {
    try {
      await _repository.deleteBreastfeeding(id);
      await loadBreastfeedings(); // Refresh data setelah dihapus
      return true;
    } catch (e) {
      return false;
    }
  }
}