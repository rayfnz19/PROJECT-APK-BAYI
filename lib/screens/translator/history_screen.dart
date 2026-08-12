import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import '../../widgets/analysis_job_tile.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncHistory = ref.watch(historyStreamProvider);

    return Scaffold(
      appBar: const SafeAppBar(title: Text('Analysis History')),
      extendBodyBehindAppBar: true,
      body: DecorativeBackground(
        child: SafeArea(
          child: asyncHistory.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Failed to load history: $e')),
            data: (jobs) {
              if (jobs.isEmpty) {
                return Center(
                  child: Text('No analysis history yet.',
                      style: Theme.of(context).textTheme.bodyMedium),
                );
              }
              return ResponsiveCenter(
                maxWidth: 560,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: jobs.length,
                  itemBuilder: (context, i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AnalysisJobTile(job: jobs[i]),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
