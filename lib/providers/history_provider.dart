import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/history_model.dart';
import '../data/history_repository.dart'; // atau sesuaikan jika foldernya data/

final historyRepositoryProvider = Provider((ref) => HistoryRepository());

final historyFilterProvider = StateProvider<LogCategory>((ref) => LogCategory.all);

final babyHistoryProvider = FutureProvider.family<List<HistoryModel>, String>((ref, childId) async {
  final repository = ref.watch(historyRepositoryProvider);
  return await repository.fetchAllLogs(childId);
});