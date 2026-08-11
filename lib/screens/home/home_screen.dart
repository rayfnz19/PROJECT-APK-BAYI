import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/analysis_job_tile.dart';
import '../../widgets/credits_badge.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/quick_action_button.dart';
import '../../widgets/responsive_center.dart';
import '../growth/growth_development_screen.dart';

/// How many recent analyses to preview on Home before handing off to the
/// full History screen via the "See more" link.
const _homeHistoryPreviewCount = 10;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Good morning';
    if (hour < 15) return 'Good afternoon';
    if (hour < 18) return 'Good evening';
    return 'Good night';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final childrenAsync = ref.watch(childrenListProvider);
    final historyAsync = ref.watch(historyStreamProvider);
    final name = user?.userMetadata?['full_name'] ?? user?.email ?? 'Parent';

    return Scaffold(
      body: DecorativeBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(childrenListProvider);
              ref.invalidate(historyStreamProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ResponsiveCenter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_greeting()}, $name 👋',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hope you have a wonderful day with your little one.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const CreditsBadge(),
                  ],
                ),
                const SizedBox(height: 20),

                      // Child age card
                      childrenAsync.when(
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const SizedBox.shrink(),
                        data: (children) {
                          if (children.isEmpty) {
                            return _EmptyChildCard(
                              onAdd: () => context.push('/profile/children'),
                            );
                          }
                          final child = children.first;
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.primary.withOpacity(0.06)),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.08),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 28,
                                  backgroundColor: AppColors.cardLight,
                                  child: Icon(Icons.child_care, color: AppColors.primary),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(child.name,
                                          style: Theme.of(context).textTheme.titleSmall),
                                      Text('Age: ${child.ageLabel}',
                                          style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      Text('Quick Action', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: QuickActionButton(
                              icon: Icons.mic_rounded,
                              label: 'Record',
                              onTap: () => context.push('/translator/record'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: QuickActionButton(
                              icon: Icons.upload_file_rounded,
                              label: 'Upload',
                              onTap: () => context.push('/translator/upload'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: QuickActionButton(
                              icon: Icons.history_rounded,
                              label: 'History',
                              onTap: () => context.push('/translator/history'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Analysis History', style: Theme.of(context).textTheme.titleSmall),
                          // Always surface the link to the full History screen
                          // as long as there's at least one entry - even just 1.
                          historyAsync.maybeWhen(
                            data: (jobs) => jobs.isNotEmpty
                                ? TextButton(
                                    onPressed: () => context.push('/translator/history'),
                                    child: const Text('See more'),
                                  )
                                : const SizedBox.shrink(),
                            orElse: () => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      historyAsync.when(
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const Text('Failed to load analysis history.'),
                        data: (jobs) {
                          if (jobs.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                'No analysis yet - record or upload a cry to get started.',
                              ),
                            );
                          }
                          final preview = jobs.take(_homeHistoryPreviewCount).toList();
                          return Column(
                            children: preview
                                .map((job) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: AnalysisJobTile(job: job),
                                    ))
                                .toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyChildCard extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyChildCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text('No child data yet. Add one to see their age!'),
          ),
          TextButton(onPressed: onAdd, child: const Text('Add')),
        ],
      ),
    );
  }
}
