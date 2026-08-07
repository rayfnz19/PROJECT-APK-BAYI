import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/diaper_model.dart';
import '../../providers/diaper_provider.dart';

class DiaperScreen extends ConsumerStatefulWidget {
  final String childId;

  const DiaperScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<DiaperScreen> createState() => _DiaperScreenState();
}

class _DiaperScreenState extends ConsumerState<DiaperScreen> {
  @override
  Widget build(BuildContext context) {
    // Memantau state diaper list berdasarkan childId
    final diaperAsync = ref.watch(diaperListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Popok (Diaper)'),
      ),
      body: diaperAsync.when(
        data: (diapers) {
          if (diapers.isEmpty) {
            return const Center(
              child: Text('Belum ada catatan popok. Silakan tambahkan!'),
            );
          }
          return ListView.builder(
            itemCount: diapers.length,
            itemBuilder: (context, index) {
              final diaper = diapers[index];
              return ListTile(
                leading: const Icon(Icons.baby_changing_station, color: Colors.blue),
                title: Text('Status: ${diaper.diaperStatus}'),
                subtitle: Text('Waktu: ${diaper.changedAt.toLocal()}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    if (diaper.id != null) {
                      await ref
                          .read(diaperListProvider(widget.childId).notifier)
                          .deleteDiaper(diaper.id!);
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
        onPressed: () => _showAddDiaperModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  // Fungsi untuk menampilkan modal tambah data diaper sederhana
  void _showAddDiaperModal(BuildContext context, WidgetRef ref) {
    String selectedStatus = 'wet'; // Pilihan default: 'wet', 'dirty', atau 'mixed'

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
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
                'Tambah Catatan Popok',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Status Popok',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'wet', child: Text('Basah (Wet)')),
                  DropdownMenuItem(value: 'dirty', child: Text('Kotor (Dirty)')),
                  DropdownMenuItem(value: 'mixed', child: Text('Keduanya (Mixed)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    selectedStatus = value;
                  }
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final newDiaper = DiaperModel(
                    childId: widget.childId,
                    diaperStatus: selectedStatus,
                    changedAt: DateTime.now(),
                  );

                  final success = await ref
                      .read(diaperListProvider(widget.childId).notifier)
                      .addDiaper(newDiaper);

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
  }
}