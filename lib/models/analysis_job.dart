enum AnalysisStatus { pending, processing, completed, failed }

AnalysisStatus _statusFromString(String? s) {
  switch (s) {
    case 'processing':
      return AnalysisStatus.processing;
    case 'completed':
      return AnalysisStatus.completed;
    case 'failed':
      return AnalysisStatus.failed;
    default:
      return AnalysisStatus.pending;
  }
}

/// One of the (up to 4) possible causes Gemini ranks for a cry, with its
/// likelihood as a percentage - e.g. {label: "Hungry", percentage: 80}.
class PossibleCause {
  final String label;
  final int percentage; // 0-100

  const PossibleCause({required this.label, required this.percentage});

  factory PossibleCause.fromMap(Map<String, dynamic> map) {
    return PossibleCause(
      label: map['label'] ?? 'Unknown',
      percentage: ((map['percentage'] as num?) ?? 0).round().clamp(0, 100),
    );
  }
}

/// The "why" behind the causes above - the acoustic qualities Gemini based
/// its guess on, plus a short overall conclusion.
class AnalysisReasoning {
  final String frequency;
  final String pitch;
  final String duration;
  final String intensity;
  final String conclusion;

  const AnalysisReasoning({
    this.frequency = '',
    this.pitch = '',
    this.duration = '',
    this.intensity = '',
    this.conclusion = '',
  });

  factory AnalysisReasoning.fromMap(Map<String, dynamic> map) {
    return AnalysisReasoning(
      frequency: map['frequency'] ?? '',
      pitch: map['pitch'] ?? '',
      duration: map['duration'] ?? '',
      intensity: map['intensity'] ?? '',
      conclusion: map['conclusion'] ?? '',
    );
  }

  bool get isEmpty =>
      frequency.isEmpty && pitch.isEmpty && duration.isEmpty && intensity.isEmpty && conclusion.isEmpty;
}

/// AI analysis result. Shape stays independent of the current provider
/// (Gemini 3.5 Flash) so switching providers later only changes what fills
/// this in, not the model or anything downstream of it.
///
/// Format (per product spec): up to 4 ranked possible causes with a
/// likelihood %, 1-2 tips derived mostly from the top cause (with a
/// little from the #2 cause), and a reasoning breakdown explaining why.
class AnalysisResult {
  final List<PossibleCause> causes; // ranked highest percentage first
  final List<String> tips;
  final AnalysisReasoning reasoning;

  const AnalysisResult({
    this.causes = const [],
    this.tips = const [],
    this.reasoning = const AnalysisReasoning(),
  });

  factory AnalysisResult.fromMap(Map<String, dynamic> map) {
    final causesList = (map['causes'] as List?)
            ?.map((e) => PossibleCause.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        const <PossibleCause>[];
    causesList.sort((a, b) => b.percentage.compareTo(a.percentage));

    return AnalysisResult(
      causes: causesList,
      tips: (map['tips'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      reasoning: map['reasoning'] is Map
          ? AnalysisReasoning.fromMap(Map<String, dynamic>.from(map['reasoning'] as Map))
          : const AnalysisReasoning(),
    );
  }

  /// The single most likely cause, for quick/compact display (e.g. in
  /// history list items). Null if the AI somehow returned zero causes.
  PossibleCause? get topCause => causes.isNotEmpty ? causes.first : null;
}

class AnalysisJob {
  final String id;
  final String userId;
  final String? childId;
  final String audioPath;
  final String source; // 'record' | 'upload'
  final int? durationSeconds;
  final AnalysisStatus status;
  final String? aiProvider;
  final AnalysisResult? result;
  final String? errorMessage;
  final int creditsSpent;
  final bool isFreeTrial;
  final DateTime createdAt;

  const AnalysisJob({
    required this.id,
    required this.userId,
    this.childId,
    required this.audioPath,
    required this.source,
    this.durationSeconds,
    required this.status,
    this.aiProvider,
    this.result,
    this.errorMessage,
    this.creditsSpent = 1,
    this.isFreeTrial = false,
    required this.createdAt,
  });

  factory AnalysisJob.fromMap(Map<String, dynamic> map) {
    final resultMap = map['result'];
    return AnalysisJob(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      childId: map['child_id']?.toString(),
      audioPath: map['audio_path'] ?? '',
      source: map['source'] ?? 'record',
      durationSeconds: map['duration_seconds'] as int?,
      status: _statusFromString(map['status']),
      aiProvider: map['ai_provider'],
      result: resultMap is Map
          ? AnalysisResult.fromMap(Map<String, dynamic>.from(resultMap))
          : null,
      errorMessage: map['error_message'],
      creditsSpent: (map['credits_spent'] as int?) ?? 1,
      isFreeTrial: map['is_free_trial'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  bool get isInProgress =>
      status == AnalysisStatus.pending || status == AnalysisStatus.processing;
}
