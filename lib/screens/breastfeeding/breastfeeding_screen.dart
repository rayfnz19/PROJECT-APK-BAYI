import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/breastfeeding_model.dart';
import '../../providers/breastfeeding_provider.dart';

class BreastfeedingScreen extends ConsumerStatefulWidget {
  final String childId;

  const BreastfeedingScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<BreastfeedingScreen> createState() => _BreastfeedingScreenState();
}

class _BreastfeedingScreenState extends ConsumerState<BreastfeedingScreen> {
  @override
  Widget build(BuildContext context) {
    // Memantau state breastfeeding list berdasarkan childId
    final breastfeedingAsync = ref.watch(breastfeedingListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Menyusui (Breastfeeding)'),
      ),
      body: breastfeedingAsync.when(
        data: (breastfeedings) {
          if (breastfeedings.isEmpty) {
            return const Center(
              child: Text('Belum ada catatan breastfeeding. Silakan tambahkan!'),
            );
          }
          return ListView.builder(
            itemCount: breastfeedings.length,
            itemBuilder: (context, index) {
              final item = breastfeedings[index];
              return ListTile(
                leading: const Icon(Icons.child_care, color: Colors.purple),
                title: Text('Sisi: ${item.side}'),
                subtitle: Text('Durasi: ${item.durationMinutes} min - Waktu: ${item.loggedTime.toLocal()}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    if (item.id != null) {
                      await ref
                          .read(breastfeedingListProvider(widget.childId).notifier)
                          .deleteBreastfeeding(item.id!);
                    }
                  },
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddBreastfeedingModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  // Fungsi untuk menampilkan modal tambah data breastfeeding
  void _showAddBreastfeedingModal(BuildContext context, WidgetRef ref) {
    final TextEditingController durationController = TextEditingController(text: '10');
    String selectedSide = 'Left';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tambah Catatan Breastfeeding',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedSide,
                    decoration: const InputDecoration(
                      labelText: 'Sisi Payudara',
                      border: OutlineInputBorder(),
                    ),
                    items: ['Left', 'Right', 'Both'].map((side) {
                      return DropdownMenuItem(value: side, child: Text(side));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setStateModal(() => selectedSide = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Durasi (Menit)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final duration = int.tryParse(durationController.text) ?? 10;
                      final newEntry = BreastfeedingModel(
                        childId: widget.childId,
                        side: selectedSide,
                        durationMinutes: duration,
                        loggedTime: DateTime.now(),
                      );

                      final success = await ref
                          .read(breastfeedingListProvider(widget.childId).notifier)
                          .addBreastfeeding(newEntry);

                      if (success && context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Simpan'),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }
}