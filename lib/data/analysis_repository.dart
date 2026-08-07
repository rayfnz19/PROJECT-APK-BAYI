import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_config.dart';
import '../models/analysis_job.dart';
import '../services/storage_service.dart';

/// Thrown by [AnalysisRepository.createJob] when the user has 0 AI Credits.
class InsufficientCreditsException implements Exception {
  @override
  String toString() => 'Not enough AI Credits';
}

/// Thrown by [AnalysisRepository.createJob] when [durationSeconds] exceeds
/// the max allowed for this user right now (5s free trial / 15s paid, or
/// whatever's currently set in app_settings.recording_limits). This is a
/// server-side check - it also protects Upload Audio, not just the timer
/// on RecordScreen, so a long file can't dodge the length limit.
class RecordingTooLongException implements Exception {
  @override
  String toString() => 'Recording is longer than allowed';
}

/// This repository is the heart of the "Baby Translator" feature.
///
/// IMPORTANT notes on the resumable design:
/// - `createJob()` only inserts a row + uploads the file, it does NOT wait for the AI result.
/// - After the row is inserted, a Database Webhook on the Supabase side
///   triggers the `analyze-cry` Edge Function independently of the
///   Flutter connection. So even if the user closes the app right after
///   uploading, the AI process on the server keeps running.
/// - `watchJob(jobId)` is used on the "Analysis Result" screen - it ALWAYS
///   reads the LATEST status from the DB first (via select), then connects
///   to realtime to listen for further changes. So whether the job is still
///   `pending`, currently `processing`, or already `completed` from earlier,
///   this screen will show the correct state regardless of previous
///   navigation history.
class AnalysisRepository {
  final SupabaseClient _client;
  final StorageService _storage;

  AnalysisRepository(this._client, this._storage);

  /// Upload audio + create a new job, ATOMICALLY spending AI Credits in the
  /// same DB transaction (see create_analysis_job() in schema.sql). The
  /// exact cost is a flat per-request amount read from the `credit_pricing`
  /// row in app_settings - so it can be changed from Supabase directly
  /// without any app update. [durationSeconds] is also validated server-side
  /// against the current free-trial/paid length limit (see
  /// [RecordingTooLongException]) - pass it whenever it's known (recordings
  /// always know it; uploads should probe it too, see UploadScreen).
  /// Throws [InsufficientCreditsException] if the user's balance is too low.
  /// The Edge Function will run automatically via the Database Webhook (see README).
  Future<AnalysisJob> createJob({
    required Uint8List audioBytes,
    required String extension,
    required String userId,
    String? childId,
    required String source, // 'record' | 'upload'
    int? durationSeconds,
  }) async {
    final path = await _storage.uploadAudioBytes(
      bytes: audioBytes,
      userId: userId,
      extension: extension,
    );

    try {
      final response = await _client.rpc('create_analysis_job', params: {
        'p_user_id': userId,
        'p_child_id': childId,
        'p_audio_path': path,
        'p_source': source,
        'p_duration_seconds': durationSeconds,
      }).single();

      return AnalysisJob.fromMap(response);
    } on PostgrestException catch (e) {
      if (e.message.contains('INSUFFICIENT_CREDITS')) {
        throw InsufficientCreditsException();
      }
      if (e.message.contains('RECORDING_TOO_LONG')) {
        throw RecordingTooLongException();
      }
      rethrow;
    }
  }

  /// Fetch a single job (one-time snapshot, used for the initial load).
  Future<AnalysisJob> getJob(String jobId) async {
    final response = await _client
        .from(AppConfig.tableAnalysisJobs)
        .select()
        .eq('id', jobId)
        .single();
    return AnalysisJob.fromMap(response);
  }

  /// Realtime stream for one specific job. Used on the Analysis Result
  /// screen so it updates automatically as soon as the Edge Function
  /// finishes processing - regardless of when the user opens/closes this screen.
  Stream<AnalysisJob> watchJob(String jobId) {
    return _client
        .from(AppConfig.tableAnalysisJobs)
        .stream(primaryKey: ['id'])
        .eq('id', jobId)
        .map((rows) => AnalysisJob.fromMap(rows.first));
  }

  /// History of all of a user's jobs, most recent first.
  Stream<List<AnalysisJob>> watchHistory(String userId) {
    return _client
        .from(AppConfig.tableAnalysisJobs)
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((e) => AnalysisJob.fromMap(e)).toList());
  }

  /// If the Database Webhook hasn't been set up yet (e.g. still in dev),
  /// this is a fallback to trigger it manually from the client. It's still
  /// recommended to use the Database Webhook in production so the process
  /// stays independent of the app.
  Future<void> triggerManually(String jobId) async {
    await _client.functions.invoke(
      AppConfig.fnAnalyzeCry,
      body: {'job_id': jobId},
    );
  }

  Future<String> getSignedAudioUrl(String path) {
    return _storage.getSignedAudioUrl(path);
  }
}
