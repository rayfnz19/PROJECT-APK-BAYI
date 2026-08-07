import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/profile_model.dart';

class ProfileRepository {
  final SupabaseClient _client;
  ProfileRepository(this._client);

  Future<ProfileModel?> getProfile(String userId) async {
    final response = await _client
        .from(AppConfig.tableProfiles)
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (response == null) return null;
    return ProfileModel.fromMap(response);
  }

  /// Parent name is optional - pass it if the user filled it in, leave it
  /// null otherwise.
  Future<void> updateProfile({
    required String userId,
    String? parentName,
  }) async {
    await _client.from(AppConfig.tableProfiles).upsert({
      'id': userId,
      'parent_name': parentName,
    });
  }
}
