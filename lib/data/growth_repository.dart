import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/growth_model.dart';

class GrowthRepository {
  final SupabaseClient _client;

  GrowthRepository(this._client);

  Future<List<GrowthModel>> getGrows(String childId) async {
    final response = await _client
        .from(AppConfig.tableGrowth)
        .select()
        .eq('child_id', childId)
        .order('measured_at', ascending: false);

    return (response as List).map((json) => GrowthModel.fromJson(json)).toList();
  }

  Future<void> addGrowth(GrowthModel grow) async {
    await _client.from(AppConfig.tableGrowth).insert(grow.toJson());
  }

  Future<void> deleteGrowth(String id) async {
    await _client.from(AppConfig.tableGrowth).delete().eq('id', id);
  }
}