import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';

class StorageService {
  final SupabaseClient _client;
  StorageService(this._client);

  /// Upload audio bytes (from a web recording, or a mobile file) and
  /// return the storage path (not the full URL, since the bucket is private -
  /// access is via a signed URL / edge function using the service role).
  Future<String> uploadAudioBytes({
    required Uint8List bytes,
    required String userId,
    required String extension, // 'webm', 'm4a', 'wav', etc.
  }) async {
    final fileName =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage.from(AppConfig.bucketCryAudio).uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(upsert: false),
        );

    return fileName;
  }

  /// Create a temporary signed URL (e.g. for replaying audio in history),
  /// since the bucket is private for the sake of privacy of users' baby recordings.
  Future<String> getSignedAudioUrl(String path, {int expiresInSeconds = 3600}) {
    return _client.storage
        .from(AppConfig.bucketCryAudio)
        .createSignedUrl(path, expiresInSeconds);
  }
}
