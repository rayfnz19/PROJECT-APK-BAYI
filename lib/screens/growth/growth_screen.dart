import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/growth_model.dart';
import '../../providers/growth_provider.dart';

class GrowthScreen extends ConsumerStatefulWidget {
  final String childId;

  const GrowthScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends ConsumerState<GrowthScreen> {
  @override
  Widget build(BuildContext context) {
    final growthAsync = ref.watch(growthListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Pertumbuhan')),
      body: growthAsync.when(
        data: (growths) {
          if (growths.isEmpty) {
            return const Center(child: Text('Belum ada catatan pertumbuhan.'));
          }
          return ListView.builder(
            itemCount: growths.length,
            itemBuilder: (context, index) {
              final item = growths[index];
              return ListTile(
                leading: const Icon(Icons.monitor_weight, color: Colors.green),
                title: Text('${item.weightKg ?? 0} kg, ${item.heightCm ?? 0} cm'),
                subtitle: Text('Tanggal: ${item.measuredAt.toString().split(' ')[0]}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => ref.read(growthListProvider(widget.childId).notifier).deleteGrowth(item.id!),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddGrowthModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddGrowthModal(BuildContext context, WidgetRef ref) {
    final weightController = TextEditingController();
    final heightController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: weightController, decoration: const InputDecoration(labelText: 'Berat (kg)'), keyboardType: TextInputType.number),
            TextField(controller: heightController, decoration: const InputDecoration(labelText: 'Tinggi (cm)'), keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final newGrowth = GrowthModel(
                  childId: widget.childId,
                  weightKg: double.tryParse(weightController.text),
                  heightCm: double.tryParse(heightController.text),
                  measuredAt: DateTime.now(),
                );
                await ref.read(growthListProvider(widget.childId).notifier).addGrowth(newGrowth);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}