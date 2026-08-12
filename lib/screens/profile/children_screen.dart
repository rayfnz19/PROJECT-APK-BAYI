import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_colors.dart';
import '../../models/child_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../widgets/decorative_background.dart';
import '../../widgets/responsive_center.dart';
import '../../widgets/safe_app_bar.dart';

class ChildrenScreen extends ConsumerWidget {
  const ChildrenScreen({super.key});

  Future<void> _showChildDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    DateTime? birthDate;
    String gender = 'L';

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Add Child'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Child's Name"),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2010),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setStateDialog(() => birthDate = picked);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        birthDate == null
                            ? 'Select date of birth'
                            : DateFormat('d MMM yyyy').format(birthDate!),
                        style: const TextStyle(color: AppColors.textDark),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      value: 'L',
                      groupValue: gender,
                      title: const Text('Male'),
                      contentPadding: EdgeInsets.zero,
                      onChanged: (v) => setStateDialog(() => gender = v!),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<String>(
                      value: 'P',
                      groupValue: gender,
                      title: const Text('Female'),
                      contentPadding: EdgeInsets.zero,
                      onChanged: (v) => setStateDialog(() => gender = v!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final user = ref.read(currentUserProvider);
                if (user == null || nameCtrl.text.trim().isEmpty) return;
                await ref.read(childrenRepositoryProvider).addChild(
                      ChildModel(
                        id: '',
                        parentId: user.id,
                        name: nameCtrl.text.trim(),
                        birthDate: birthDate,
                        gender: gender,
                      ),
                    );
                ref.invalidate(childrenListProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncChildren = ref.watch(childrenListProvider);

    return Scaffold(
      appBar: const SafeAppBar(title: Text('Child Data')),
      extendBodyBehindAppBar: true,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showChildDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: DecorativeBackground(
        child: SafeArea(
          child: asyncChildren.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Failed to load: $e')),
            data: (children) {
              if (children.isEmpty) {
                return Center(
                  child: Text('No child data yet.',
                      style: Theme.of(context).textTheme.bodyMedium),
                );
              }
              return ResponsiveCenter(
                maxWidth: 560,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: children.length,
                  itemBuilder: (context, i) {
                    final c = children[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.cardLight,
                            child: Icon(
                              c.gender == 'P' ? Icons.girl : Icons.boy,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('Age: ${c.ageLabel}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                            onPressed: () async {
                              await ref.read(childrenRepositoryProvider).deleteChild(c.id);
                              ref.invalidate(childrenListProvider);
                            },
                          ),
                        ),
                      ),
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
