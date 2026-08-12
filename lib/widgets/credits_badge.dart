import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/app_colors.dart';
import '../providers/app_providers.dart';

/// Small pill showing the user's AI Credits balance. Tap to go top up.
/// Drop this into any AppBar's `actions` or inline in a screen body.
class CreditsBadge extends ConsumerWidget {
  const CreditsBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(creditsBalanceProvider);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/credits'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              balance.when(
                data: (v) => '$v AI Credits',
                loading: () => '...',
                error: (_, __) => '-',
              ),
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
