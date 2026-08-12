import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/milestone_provider.dart';

class MilestoneScreen extends ConsumerWidget {
  const MilestoneScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedAge = ref.watch(selectedAgeProvider);
    final milestoneAsync = ref.watch(milestoneProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Title
              const Text(
                'Development Milestone',
                style: TextStyle(fontSize, 22, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Track progress & quests based on toddler age',
                style: TextStyle(fontSize, 14, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // Filter Usia (1 - 5 Tahun) Horizontal Selector
              SizedBox(
                height: 45,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 5,
                  itemBuilder: (context, index) {
                    final age = index + 1;
                    final isSelected = selectedAge == age;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text('$age Tahun'),
                        selected: isSelected,
                        selectedColor: const Color(0xFF4A90E2),
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            ref.read(selectedAgeProvider.notifier).state = age;
                            ref.read(milestoneProvider.notifier).loadMilestones();
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Daftar Quest Milestone
              Expanded(
                child: milestoneAsync.when(
                  data: (milestones) {
                    if (milestones.isEmpty) {
                      return const Center(child: Text('Belum ada data milestone untuk usia ini.'));
                    }
                    return ListView.builder(
                      itemCount: milestones.length,
                      itemBuilder: (context, index) {
                        final item = milestones[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 1,
                          child: CheckboxListTile(
                            title: Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                                color: item.isCompleted ? Colors.grey : Colors.black87,
                              ),
                            ),
                            subtitle: Text(
                              item.category,
                              style: const TextStyle(fontSize: 12, color: Color(0xFF4A90E2)),
                            ),
                            secondary: Icon(
                              item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: item.isCompleted ? Colors.green : Colors.grey,
                            ),
                            value: item.isCompleted,
                            onChanged: (bool? value) {
                              ref.read(milestoneProvider.notifier).toggleMilestone(item.id);
                            },
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => Center(child: Text('Error: $err')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}