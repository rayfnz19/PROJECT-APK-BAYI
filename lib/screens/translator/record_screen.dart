import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import '../../core/app_colors.dart';
import '../../data/analysis_repository.dart';
import '../../models/recording_limits.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../services/audio_bytes_reader.dart';
import '../../widgets/child_selector.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/safe_app_bar.dart';
import '../../widgets/responsive_center.dart';

class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  final _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isUploading = false;
  int _seconds = 0;
  Timer? _timer;
  String? _error;

  // Loaded once when the screen opens - whether this recording is the
  // one-time free trial (short, no credits) or a paid one (longer, spends
  // an AI Credit). Both lengths + the free-trial on/off switch come from
  // Supabase (app_settings), not hardcoded here.
  RecordingSession? _session;
  bool _loadingSession = true;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    try {
      final session = await ref.read(recordingSessionProvider.future);
      if (mounted) {
        setState(() {
        _session = session;
        _loadingSession = false;
      });
      }
    } catch (_) {
      // Fall back to the paid default if settings can't be fetched (e.g.
      // briefly offline) - server-side create_analysis_job() is still the
      // real source of truth for whether this ends up free or paid.
      if (mounted) {
        setState(() {
        _session = const RecordingSession(maxSeconds: 15, isFreeTrial: false);
        _loadingSession = false;
      });
      }
    }
  }

  int get _maxSeconds => _session?.maxSeconds ?? 15;

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopAndSubmit();
      return;
    }

    if (!kIsWeb) {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) return;
      }
    }

    final String path;
    if (kIsWeb) {
      path = 'baby_cry_${DateTime.now().millisecondsSinceEpoch}.webm';
    } else {
      final dir = await getTemporaryDirectory();
      path = '${dir.path}/baby_cry_${DateTime.now().millisecondsSinceEpoch}.m4a';
    }

    await _recorder.start(const RecordConfig(), path: path);
    setState(() {
      _isRecording = true;
      _seconds = 0;
      _error = null;
    });

    // Auto-stops (and auto-submits) the instant the allowed length is hit -
    // 5s for the free trial, 15s for paid, whichever applies to THIS user
    // right now (see _loadSession above).
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _seconds++);
      if (_seconds >= _maxSeconds) {
        _stopAndSubmit();
      }
    });
  }

  Future<void> _stopAndSubmit() async {
    _timer?.cancel();
    final path = await _recorder.stop();
    final recordedSeconds = _seconds;
    setState(() => _isRecording = false);

    if (path == null) return;

    if (recordedSeconds < 1) {
      setState(() => _error = 'Recording was too short - try again.');
      return;
    }

    await _submit(path, durationSeconds: recordedSeconds);
  }

  Future<void> _submit(String pathOrBlobUrl, {required int durationSeconds}) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() {
      _isUploading = true;
      _error = null;
    });

    try {
      final bytes = await readRecordedBytes(pathOrBlobUrl);
      const ext = kIsWeb ? 'webm' : 'm4a';
      final childId = ref.read(activeChildProvider)?.id;

      final job = await ref.read(analysisRepositoryProvider).createJob(
            audioBytes: bytes,
            extension: ext,
            userId: user.id,
            childId: childId,
            source: 'record',
            durationSeconds: durationSeconds,
          );

      // Manual-trigger fallback in case the Database Webhook isn't set up yet.
      // Safe to call twice - the Edge Function should be idempotent
      // (it checks the job status before reprocessing).
      unawaited(ref.read(analysisRepositoryProvider).triggerManually(job.id));

      // The free trial (if this was one) is now used up server-side -
      // refresh balance/session state so the rest of the app reflects it
      // (e.g. next visit to this screen will show the paid duration).
      ref.invalidate(recordingSessionProvider);

      if (mounted) context.go('/analysis/${job.id}');
    } on InsufficientCreditsException {
      if (mounted) {
        setState(() => _isUploading = false);
        _showOutOfCreditsDialog();
      }
      return;
    } on RecordingTooLongException {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _error = 'Recording limit changed - please try recording again.';
        });
      }
      return;
    } catch (e) {
      setState(() => _error = 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showOutOfCreditsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Out of AI Credits'),
        content: const Text(
          "You don't have any AI Credits left. Top up to keep using Baby Translator.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.push('/credits');
            },
            child: const Text('Get Credits'),
          ),
        ],
      ),
    );
  }

  String get _timerLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SafeAppBar(title: Text('Record Audio')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: Center(
            child: ResponsiveCenter(
              maxWidth: 440,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_loadingSession) ...[
                    const CircularProgressIndicator(),
                  ] else if (_isUploading) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text('Uploading audio...'),
                  ] else ...[
                    const ChildSelector(),
                    const SizedBox(height: 20),
                    if (_session!.isFreeTrial) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.glow.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '✨ Free trial recording - no AI Credit used',
                          style: TextStyle(
                            color: AppColors.glowDeep,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      'Record up to $_maxSeconds seconds of crying sound',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 32),
                    GestureDetector(
                      onTap: _toggleRecording,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: _isRecording ? AppColors.danger : AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isRecording ? AppColors.danger : AppColors.primary)
                                  .withValues(alpha: 0.35),
                              blurRadius: 24,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isRecording
                          ? _timerLabel
                          : '00:${_maxSeconds.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    if (!_session!.isFreeTrial) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Uses AI Credits',
                        style: TextStyle(color: AppColors.mist, fontSize: 12),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(_error!, style: const TextStyle(color: AppColors.danger)),
                    ],
                  ],
                ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
