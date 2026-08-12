import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/milestone_model.dart';
import '../data/milestone_repository.dart';

final milestoneRepositoryProvider = Provider((ref) => MilestoneRepository());

// State untuk menyimpan filter usia yang sedang dipilih (default 1 tahun)
final selectedAgeProvider = StateProvider<int>((ref) => 1);

class MilestoneNotifier extends StateNotifier<AsyncValue<List<MilestoneItem>>> {
  final MilestoneRepository _repository;
  final Ref _ref;
  final String childId;

  MilestoneNotifier(this._repository, this._ref, this.childId) : super(const AsyncValue.loading()) {
    loadMilestones();
  }

  // Mengambil data milestone berdasarkan usia dan childId
  Future<void> loadMilestones() async {
    state = const AsyncValue.loading();
    try {
      final age = _ref.read(selectedAgeProvider);
      final items = await _repository.fetchMilestonesByAge(age, childId);
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // Mengubah status centang secara lokal lalu menyimpannya ke Supabase
  Future<void> toggleMilestone(String id) async {
    state.whenData((items) async {
      final updated = items.map((item) {
        if (item.id == id) {
          return MilestoneItem(
            id: item.id,
            title: item.title,
            category: item.category,
            targetAgeYears: item.targetAgeYears,
            isCompleted: !item.isCompleted,
          );
        }
        return item;
      }).toList();
      
      // Update state secara instan (optimistic update)
      state = AsyncValue.data(updated);

      // Kirim perubahan ke database Supabase
      final targetItem = updated.firstWhere((item) => item.id == id);
      await _repository.toggleMilestoneStatus(
        childId, 
        int.parse(targetItem.id), 
        targetItem.isCompleted,
      );
    });
  }
}

// Menggunakan .family agar provider ini bisa menerima parameter childId
final milestoneProvider = StateNotifierProvider.family<MilestoneNotifier, AsyncValue<List<MilestoneItem>>, String>((ref, childId) {
  final repo = ref.watch(milestoneRepositoryProvider);
  return MilestoneNotifier(repo, ref, childId);
});