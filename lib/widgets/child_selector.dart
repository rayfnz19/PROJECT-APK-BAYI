import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/app_colors.dart';
import '../providers/app_providers.dart';

/// Lets the user pick which child this recording/upload is for - shown on
/// both RecordScreen and UploadScreen. Backed by [activeChildProvider], so
/// the selection is shared across both screens (pick once, stays picked).
///
/// The chosen child's age/gender gets sent along with the audio to the AI
/// (see the `analyze-cry` Edge Function) - crying patterns genuinely differ
/// between e.g. a newborn and a 10-month-old, so this improves
/// classification accuracy. If there's no child added yet, this shows a
/// prompt to add one instead of a picker.
class ChildSelector extends ConsumerWidget {
  const ChildSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childrenAsync = ref.watch(childrenListProvider);

    return childrenAsync.when(
      loading: () => const SizedBox(height: 44),
      error: (_, __) => const SizedBox.shrink(),
      data: (children) {
        if (children.isEmpty) {
          return InkWell(
            onTap: () => context.push('/profile/children'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cardLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.child_care, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      "Add your child's data for a more accurate result",
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: AppColors.mist),
                ],
              ),
            ),
          );
        }

        // Default to the first child the moment at least one exists, so
        // there's always a valid selection without the user having to tap
        // anything if they only have one child.
        final selected = ref.watch(activeChildProvider);
        final current =
            children.any((c) => c.id == selected?.id) ? selected : children.first;
        if (current?.id != selected?.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(activeChildProvider.notifier).state = current;
          });
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.cardLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: current?.id,
              icon: const Icon(Icons.expand_more, color: AppColors.primary),
              items: children
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Row(
                        children: [
                          const Icon(Icons.child_care, size: 18, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Text('${c.name} (${c.ageLabel})'),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id == null) return;
                final child = children.firstWhere((c) => c.id == id);
                ref.read(activeChildProvider.notifier).state = child;
              },
            ),
          ),
        );
      },
    );
  }
}
