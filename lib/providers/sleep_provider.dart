import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/sleep_repository.dart';
import '../models/sleep_model.dart';
import 'app_providers.dart';

// 1. Provider untuk Repository Sleep
final sleepRepositoryProvider = Provider<SleepRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SleepRepository(client);
});

// 2. StateNotifier / AsyncNotifier untuk mengelola list data sleep berdasarkan childId
final sleepListProvider = StateNotifierProvider.family<SleepNotifier, AsyncValue<List<SleepModel>>, String>((ref, childId) {
  final repository = ref.watch(sleepRepositoryProvider);
  return SleepNotifier(repository, childId);
});

class SleepNotifier extends StateNotifier<AsyncValue<List<SleepModel>>> {
  final SleepRepository _repository;
  final String _childId;

  SleepNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadSleeps();
  }

  // Mengambil data sleep
  Future<void> loadSleeps() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getSleeps(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data sleep baru
  Future<bool> addSleep(SleepModel sleep) async {
    try {
      await _repository.addSleep(sleep);
      await loadSleeps(); // Refresh data setelah berhasil ditambah
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data sleep
  Future<bool> deleteSleep(String id) async {
    try {
      await _repository.deleteSleep(id);
      await loadSleeps(); // Refresh data setelah dihapus
      return true;
    } catch (e) {
      return false;
    }
  }
}