import 'dart:async';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../data/analysis_repository.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/child_selector.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  PlatformFile? _picked;
  int? _pickedDurationSeconds;
  bool _probingDuration = false;
  bool _isUploading = false;
  String? _error;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true, // important: request bytes directly (also needed for web)
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    setState(() {
      _picked = file;
      _pickedDurationSeconds = null;
      _error = null;
      _probingDuration = true;
    });

    final seconds = await _probeDurationSeconds(file.bytes);
    if (mounted) {
      setState(() {
        _pickedDurationSeconds = seconds;
        _probingDuration = false;
      });
    }
  }

  /// Same duration cap as RecordScreen's timer applies here too - loads the
  /// picked file into a throwaway AudioPlayer just to read its length,
  /// without actually playing it out loud.
  Future<int?> _probeDurationSeconds(Uint8List? bytes) async {
    if (bytes == null) return null;
    final player = AudioPlayer();
    try {
      await player.setSourceBytes(bytes);
      final duration = await player.getDuration();
      return duration?.inSeconds;
    } catch (_) {
      // Couldn't determine duration (unsupported format for probing, etc).
      // Let it through client-side - create_analysis_job() still enforces
      // the cap server-side whenever duration IS known, this only affects
      // the friendly up-front warning.
      return null;
    } finally {
      await player.dispose();
    }
  }

  bool _exceedsLimit(int maxSeconds) {
    return _pickedDurationSeconds != null && _pickedDurationSeconds! > maxSeconds;
  }

  Future<void> _submit() async {
    final file = _picked;
    final user = ref.read(currentUserProvider);
    if (file == null || file.bytes == null || user == null) return;

    setState(() {
      _isUploading = true;
      _error = null;
    });

    try {
      final ext = (file.extension ?? 'mp3').toLowerCase();
      final childId = ref.read(activeChildProvider)?.id;
      final job = await ref.read(analysisRepositoryProvider).createJob(
            audioBytes: file.bytes!,
            extension: ext,
            userId: user.id,
            childId: childId,
            source: 'upload',
            durationSeconds: _pickedDurationSeconds,
          );

      unawaited(ref.read(analysisRepositoryProvider).triggerManually(job.id));

      // In case this upload was what used up the free trial, refresh so
      // the rest of the app (e.g. RecordScreen) reflects that.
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
          _error = 'This file is longer than allowed - pick a shorter clip.';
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

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(recordingSessionProvider);

    return Scaffold(
      appBar: const SafeAppBar(title: Text('Upload Audio')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: Center(
            child: ResponsiveCenter(
              maxWidth: 440,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ChildSelector(),
                    const SizedBox(height: 16),
                    sessionAsync.when(
                      loading: () => const SizedBox(height: 28),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (session) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: session.isFreeTrial
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.glow.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '✨ Free trial - max ${session.maxSeconds}s, no AI Credit used',
                                  style: const TextStyle(
                                    color: AppColors.glowDeep,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : Text(
                                'Uses AI Credits - max ${session.maxSeconds}s',
                                style: const TextStyle(color: AppColors.mist, fontSize: 12),
                              ),
                      ),
                    ),
                    InkWell(
                      onTap: _pickFile,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: AppColors.cardLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.upload_file_rounded,
                                  size: 26, color: AppColors.primary),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _picked?.name ?? 'Choose an audio file from your device',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (_probingDuration) ...[
                              const SizedBox(height: 8),
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ] else if (_pickedDurationSeconds != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Duration: ${_pickedDurationSeconds}s',
                                style: const TextStyle(fontSize: 11, color: AppColors.mist),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    // Inline warning the moment we know the picked file is too
                    // long for this user's current limit - saves a round trip
                    // to the server, which enforces the same cap either way.
                    if (sessionAsync.hasValue &&
                        _exceedsLimit(sessionAsync.value!.maxSeconds)) ...[
                      const SizedBox(height: 12),
                      Text(
                        'This file is ${_pickedDurationSeconds}s long, but the limit right '
                        'now is ${sessionAsync.value!.maxSeconds}s. Pick a shorter clip.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.danger, fontSize: 12),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: AppColors.danger)),
                    ],
                    const SizedBox(height: 24),
                    if (_isUploading)
                      const CircularProgressIndicator()
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: (_picked == null ||
                                  (sessionAsync.hasValue &&
                                      _exceedsLimit(sessionAsync.value!.maxSeconds)))
                              ? null
                              : _submit,
                          child: const Text('Analyze Now'),
                        ),
                      ),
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
