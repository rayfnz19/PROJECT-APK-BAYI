import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/diaper_repository.dart';
import '../models/diaper_model.dart';
import 'app_providers.dart';

// 1. Provider untuk Repository Diaper
final diaperRepositoryProvider = Provider<DiaperRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return DiaperRepository(client);
});

// 2. StateNotifier / AsyncNotifier untuk mengelola list data diaper berdasarkan childId
final diaperListProvider = StateNotifierProvider.family<DiaperNotifier, AsyncValue<List<DiaperModel>>, String>((ref, childId) {
  final repository = ref.watch(diaperRepositoryProvider);
  return DiaperNotifier(repository, childId);
});

class DiaperNotifier extends StateNotifier<AsyncValue<List<DiaperModel>>> {
  final DiaperRepository _repository;
  final String _childId;

  DiaperNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadDiapers();
  }

  // Mengambil data diaper
  Future<void> loadDiapers() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getDiapers(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data diaper baru
  Future<bool> addDiaper(DiaperModel diaper) async {
    try {
      await _repository.addDiaper(diaper);
      await loadDiapers(); // Refresh data setelah berhasil ditambah
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data diaper
  Future<bool> deleteDiaper(String id) async {
    try {
      await _repository.deleteDiaper(id);
      await loadDiapers(); // Refresh data setelah dihapus
      return true;
    } catch (e) {
      return false;
    }
  }
}