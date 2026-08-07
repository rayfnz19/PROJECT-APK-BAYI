import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/feeding_repository.dart';
import '../models/feeding_model.dart';
import 'app_providers.dart'; // Menyesuaikan dengan provider supabaseClientProvider yang sudah ada

// 1. Provider untuk Repository Feeding
final feedingRepositoryProvider = Provider<FeedingRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return FeedingProviderUtils.createRepository(client); // Menggunakan client dari existing provider
});

class FeedingProviderUtils {
  static FeedingRepository createRepository(var client) {
    return FeedingRepository(client);
  }
}

// 2. StateNotifier / AsyncNotifier untuk mengelola list data feeding berdasarkan childId
final feedingListProvider = StateNotifierProvider.family<FeedingNotifier, AsyncValue<List<FeedingModel>>, String>((ref, childId) {
  final repository = ref.watch(feedingRepositoryProvider);
  return FeedingNotifier(repository, childId);
});

class FeedingNotifier extends StateNotifier<AsyncValue<List<FeedingModel>>> {
  final FeedingRepository _repository;
  final String _childId;

  FeedingNotifier(this._repository, this._childId) : super(const AsyncValue.loading()) {
    loadFeedings();
  }

  // Mengambil data feeding
  Future<void> loadFeedings() async {
    state = const AsyncValue.loading();
    try {
      final data = await _repository.getFeedings(_childId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Menambah data feeding baru
  Future<bool> addFeeding(FeedingModel feeding) async {
    try {
      await _repository.addFeeding(feeding);
      await loadFeedings(); // Refresh data setelah berhasil ditambah
      return true;
    } catch (e) {
      return false;
    }
  }

  // Menghapus data feeding
  Future<bool> deleteFeeding(String id) async {
    try {
      await _repository.deleteFeeding(id);
      await loadFeedings(); // Refresh data setelah dihapus
      return true;
    } catch (e) {
      return false;
    }
  }
}