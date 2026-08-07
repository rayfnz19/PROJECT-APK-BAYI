import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/sleep_model.dart';
import '../../providers/sleep_provider.dart';

class SleepScreen extends ConsumerStatefulWidget {
  final String childId;

  const SleepScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  @override
  Widget build(BuildContext context) {
    // Memantau state sleep list berdasarkan childId
    final sleepAsync = ref.watch(sleepListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Tidur (Sleep)'),
      ),
      body: sleepAsync.when(
        data: (sleeps) {
          if (sleeps.isEmpty) {
            return const Center(
              child: Text('Belum ada catatan tidur. Silakan tambahkan!'),
            );
          }
          return ListView.builder(
            itemCount: sleeps.length,
            itemBuilder: (context, index) {
              final sleep = sleeps[index];
              return ListTile(
                leading: const Icon(Icons.bedtime, color: Colors.indigo),
                title: Text('Mulai: ${sleep.startTime.toLocal()}'),
                subtitle: Text(sleep.endTime != null ? 'Selesai: ${sleep.endTime!.toLocal()}' : 'Sedang tidur...'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    if (sleep.id != null) {
                      await ref
                          .read(sleepListProvider(widget.childId).notifier)
                          .deleteSleep(sleep.id!);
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
        onPressed: () => _showAddSleepModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  // Fungsi untuk menampilkan modal tambah data sleep sederhana
  void _showAddSleepModal(BuildContext context, WidgetRef ref) {
    final TextEditingController notesController = TextEditingController();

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
                'Tambah Catatan Tidur',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final newSleep = SleepModel(
                    childId: widget.childId,
                    startTime: DateTime.now(),
                    notes: notesController.text.isNotEmpty ? notesController.text : null,
                  );

                  final success = await ref
                      .read(sleepListProvider(widget.childId).notifier)
                      .addSleep(newSleep);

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