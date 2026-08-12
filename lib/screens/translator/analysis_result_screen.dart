import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../models/analysis_job.dart';
import '../../models/recording_limits.dart';
import '../../providers/app_providers.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

/// This screen is the core of the "must not fail even when navigating away" feature.
///
/// It doesn't store any progress in local state - the single source of
/// truth is the `analysis_jobs` row in Supabase. The
/// `analysisJobStreamProvider(jobId)` provider will:
/// 1. Fetch the LATEST status of this job from the DB as soon as the screen
///    opens (so if it's already `completed` from earlier, the result shows
///    right away without waiting for anything).
/// 2. Connect to Supabase Realtime to listen for further changes
///    if the job is still `pending`/`processing`.
///
/// So whether the user reloads the browser, switches tabs, or comes
/// back tomorrow - this screen will always show the correct state.
class AnalysisResultScreen extends ConsumerWidget {
  final String jobId;
  const AnalysisResultScreen({super.key, required this.jobId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncJob = ref.watch(analysisJobStreamProvider(jobId));

    return Scaffold(
      appBar: const SafeAppBar(
        title: Text('Analysis Result'),
        // This screen is reachable straight from a push notification or a
        // bare '/analysis/:jobId' URL with no page stack behind it -
        // that's the exact case SafeAppBar exists for. History is the
        // more useful landing spot than Home if there's nothing to pop.
        fallback: '/translator/history',
      ),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: asyncJob.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Failed to load job: $e')),
            data: (job) => _JobBody(job: job),
          ),
        ),
      ),
    );
  }
}

class _JobBody extends StatelessWidget {
  final AnalysisJob job;
  const _JobBody({required this.job});

  @override
  Widget build(BuildContext context) {
    switch (job.status) {
      case AnalysisStatus.pending:
      case AnalysisStatus.processing:
        return _ProcessingState(job: job);
      case AnalysisStatus.completed:
        return _CompletedState(job: job);
      case AnalysisStatus.failed:
        return _FailedState(job: job);
    }
  }
}

class _ProcessingState extends StatelessWidget {
  final AnalysisJob job;
  const _ProcessingState({required this.job});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ResponsiveCenter(
        maxWidth: 440,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                job.status == AnalysisStatus.pending
                    ? 'Waiting to be processed...'
                    : 'AI is analyzing the sound...',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'You can move to another page, this process will still '
                'run on the server. Come back here later to see the results.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.mist),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletedState extends ConsumerWidget {
  final AnalysisJob job;
  const _CompletedState({required this.job});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = job.result;
    if (result == null || result.causes.isEmpty) {
      return const Center(child: Text('Result not found.'));
    }

    // A job created on the free trial stays `isFreeTrial: true` forever in
    // the DB (it's a record of how it was generated) - but we don't want
    // the blur to stay forever too. Once the user has ever bought AI
    // Credits, unlock it here even for results generated before they paid.
    final hasPurchased = ref.watch(hasPurchasedCreditsProvider).asData?.value ?? false;
    final isLocked = job.isFreeTrial && !hasPurchased;

    final topCause = result.causes.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            // Header card - highlights the single most likely cause.
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.06)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/bintang.png',
                    width: 40,
                    height: 40,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.child_care,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    topCause.label,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${topCause.percentage}% likely',
                    style: const TextStyle(color: AppColors.mist, fontSize: 12),
                  ),
                ],
              ),
            ),

            // Possible causes - ranked, with a percentage bar each. On the
            // free trial, only cause #1 (already shown above) is unlocked;
            // the rest are shown as a blurred teaser so the user can see
            // there's more without reading it.
            const SizedBox(height: 24),
            const Text('Possible Causes', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _CauseBar(cause: result.causes.first),
                  if (result.causes.length > 1) ...[
                    const SizedBox(height: 12),
                    if (isLocked)
                      _BlurredCauses(causes: result.causes.skip(1).toList())
                    else
                      for (var i = 1; i < result.causes.length; i++) ...[
                        if (i > 1) const SizedBox(height: 12),
                        _CauseBar(cause: result.causes[i]),
                      ],
                  ],
                ],
              ),
            ),

            if (isLocked) ...[
              // Free trial (and not yet purchased): everything past the top
              // cause is locked behind a single upgrade card instead of the
              // full Tips/Reasoning sections below.
              const SizedBox(height: 24),
              _UpgradeTeaserCard(paidMaxSecondsAsync: ref.watch(recordingLimitsProvider)),
            ] else ...[
              // Tips - derived mostly from the top cause.
              if (result.tips.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text('Tips', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ...result.tips.map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: const Icon(Icons.lightbulb_outline, color: AppColors.primary),
                        title: Text(tip),
                      ),
                    ),
                  ),
                ),
              ],

              // Reasoning - why the AI thinks this, broken down by acoustic trait.
              if (!result.reasoning.isEmpty) ...[
                const SizedBox(height: 24),
                const Text('Why We Think So', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (result.reasoning.frequency.isNotEmpty)
                        _ReasoningRow(label: 'Frequency', value: result.reasoning.frequency),
                      if (result.reasoning.pitch.isNotEmpty)
                        _ReasoningRow(label: 'Pitch', value: result.reasoning.pitch),
                      if (result.reasoning.duration.isNotEmpty)
                        _ReasoningRow(label: 'Duration', value: result.reasoning.duration),
                      if (result.reasoning.intensity.isNotEmpty)
                        _ReasoningRow(label: 'Intensity', value: result.reasoning.intensity),
                      if (result.reasoning.conclusion.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(height: 1),
                        ),
                        Text(
                          result.reasoning.conclusion,
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],

            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                job.isFreeTrial
                    ? 'Free trial - no AI Credit used'
                    : 'Cost: ${job.creditsSpent} AI Credit${job.creditsSpent > 1 ? 's' : ''}',
                style: const TextStyle(color: AppColors.mist, fontSize: 11),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CauseBar extends StatelessWidget {
  final PossibleCause cause;
  const _CauseBar({required this.cause});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(cause.label,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            Text('${cause.percentage}%',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: cause.percentage / 100,
            minHeight: 8,
            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
        ),
      ],
    );
  }
}

/// Renders the locked (non-top) causes as normal `_CauseBar`s but blurred,
/// with a lock pill overlaid on top - a "there's more here" teaser rather
/// than just an empty gap.
class _BlurredCauses extends StatelessWidget {
  final List<PossibleCause> causes;
  const _BlurredCauses({required this.causes});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/credits'),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: IgnorePointer(
              child: Column(
                children: [
                  for (var i = 0; i < causes.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _CauseBar(cause: causes[i]),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  '${causes.length} more cause${causes.length > 1 ? 's' : ''} locked',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The upgrade pitch shown on the free-trial result instead of the full
/// Tips + Reasoning sections. Lists exactly what upgrading unlocks - the
/// "longer recordings" line reflects the live `paid_max_seconds` app
/// setting rather than a hardcoded number.
class _UpgradeTeaserCard extends StatelessWidget {
  final AsyncValue<RecordingLimits> paidMaxSecondsAsync;
  const _UpgradeTeaserCard({required this.paidMaxSecondsAsync});

  @override
  Widget build(BuildContext context) {
    // Falls back to the schema.sql default (15s) while the setting is
    // still loading or if it fails to fetch, so the card never shows a
    // blank/broken line.
    final paidMaxSeconds = paidMaxSecondsAsync.asData?.value.paidMaxSeconds ?? 15;

    final perks = [
      'The other possible causes, ranked',
      'Why the AI reached that conclusion',
      'Tips you can try right away',
      'Longer recordings (up to ${paidMaxSeconds}s)',
      'Your full analysis history',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Upgrade to see:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          for (final perk in perks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(perk, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.go('/credits'),
              child: const Text('Upgrade Now'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasoningRow extends StatelessWidget {
  final String label;
  final String value;
  const _ReasoningRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _FailedState extends StatelessWidget {
  final AnalysisJob job;
  const _FailedState({required this.job});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ResponsiveCenter(
        maxWidth: 440,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              const Text('Analysis failed', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                job.errorMessage ?? 'An error occurred, please try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.mist),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/translator/record'),
                child: const Text('Try Recording Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
