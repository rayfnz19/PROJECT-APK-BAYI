import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/growth_repository.dart';
import '../models/growth_model.dart';
import 'app_providers.dart';

// 1. Provider untuk Repository Growth
final growthRepositoryProvider = Provider<GrowthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return GrowthRepository(client);
});

// 2. StateNotifier untuk mengelola list data growth berdasarkan childId
final growthListProvider = StateNotifierProvider.family<GrowthNotifier, AsyncValue<List<GrowthModel>>, String>((ref, childId) {
  final repository = ref.watch(growthRepositoryProvider);
  return GrowthNotifier(repository, childId);
});

class GrowthNotifier extends StateNotifier<AsyncValue<List<GrowthModel>>> {
  final GrowthRepository _repository;
  final String _childId;

  GrowthNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadGrowths();
  }

  // Mengambil data growth
  Future<void> loadGrowths() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getGrowths(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data growth baru
  Future<bool> addGrowth(GrowthModel growth) async {
    try {
      await _repository.addGrowth(growth);
      await loadGrowths(); // Refresh data
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data growth
  Future<bool> deleteGrowth(String id) async {
    try {
      await _repository.deleteGrowth(id);
      await loadGrowths(); // Refresh data
      return true;
    } catch (e) {
      return false;
    }
  }
}