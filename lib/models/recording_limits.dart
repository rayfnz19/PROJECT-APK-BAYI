/// Raw settings read from the `recording_limits` row in app_settings.
class RecordingLimits {
  final bool freeTrialEnabled;
  final int freeTrialSeconds;
  final int paidMaxSeconds;

  const RecordingLimits({
    required this.freeTrialEnabled,
    required this.freeTrialSeconds,
    required this.paidMaxSeconds,
  });

  factory RecordingLimits.fromMap(Map<String, dynamic> map) {
    return RecordingLimits(
      freeTrialEnabled: map['free_trial_enabled'] ?? true,
      freeTrialSeconds: (map['free_trial_seconds'] as num?)?.toInt() ?? 5,
      paidMaxSeconds: (map['paid_max_seconds'] as num?)?.toInt() ?? 15,
    );
  }

  /// Fallback used only if the settings row can't be fetched (e.g. briefly
  /// offline) - matches the defaults seeded in schema.sql.
  static const fallback = RecordingLimits(
    freeTrialEnabled: true,
    freeTrialSeconds: 5,
    paidMaxSeconds: 15,
  );
}

/// What THIS user's next recording session actually looks like, combining
/// the settings above with whether they've already used their one-time
/// free trial. This is what RecordScreen actually needs to know.
class RecordingSession {
  final int maxSeconds;
  final bool isFreeTrial;

  const RecordingSession({required this.maxSeconds, required this.isFreeTrial});
}
