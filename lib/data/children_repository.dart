import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/child_model.dart';
import '../services/hive_service.dart';

class ChildrenRepository {
  final SupabaseClient _client;
  ChildrenRepository(this._client);

  Future<List<ChildModel>> getChildren(String parentId) async {
    try {
      final response = await _client
          .from(AppConfig.tableChildren)
          .select()
          .eq('parent_id', parentId)
          .order('created_at');

      final items = (response as List)
          .map((e) => ChildModel.fromMap(e as Map<String, dynamic>))
          .toList();

      await _cache(parentId, items);
      return items;
    } catch (_) {
      return _readCache(parentId);
    }
  }

  Future<ChildModel> addChild(ChildModel child) async {
    final response = await _client
        .from(AppConfig.tableChildren)
        .insert(child.toInsertMap())
        .select()
        .single();
    return ChildModel.fromMap(response);
  }

  Future<void> updateChild(ChildModel child) async {
    await _client
        .from(AppConfig.tableChildren)
        .update(child.toInsertMap())
        .eq('id', child.id);
  }

  Future<void> deleteChild(String id) async {
    await _client.from(AppConfig.tableChildren).delete().eq('id', id);
  }

  Future<void> _cache(String parentId, List<ChildModel> items) async {
    final box = HiveService.childrenBox;
    await box.put(
      parentId,
      items
          .map((c) => {
                'id': c.id,
                'parent_id': c.parentId,
                'name': c.name,
                'birth_date': c.birthDate?.toIso8601String(),
                'gender': c.gender,
              })
          .toList(),
    );
  }

  List<ChildModel> _readCache(String parentId) {
    final raw = HiveService.childrenBox.get(parentId);
    if (raw == null) return [];
    return (raw as List)
        .map((e) => ChildModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
