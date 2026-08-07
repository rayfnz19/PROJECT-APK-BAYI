import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/feeding_model.dart';
import '../../providers/feeding_provider.dart';

class FeedingScreen extends ConsumerStatefulWidget {
  final String childId;

  const FeedingScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<FeedingScreen> createState() => _FeedingScreenState();
}

class _FeedingScreenState extends ConsumerState<FeedingScreen> {
  @override
  Widget build(BuildContext context) {
    // Memantau state feeding list berdasarkan childId
    final feedingAsync = ref.watch(feedingListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Pemberian Makan (Feeding)'),
      ),
      body: feedingAsync.when(
        data: (feedings) {
          if (feedings.isEmpty) {
            return const Center(
              child: Text('Belum ada catatan feeding. Silakan tambahkan!'),
            );
          }
          return ListView.builder(
            itemCount: feedings.length,
            itemBuilder: (context, index) {
              final feeding = feedings[index];
              return ListTile(
                leading: const Icon(Icons.restaurant, color: Colors.orange),
                title: Text('Tipe: ${feeding.feedingType}'),
                subtitle: Text('Jumlah: ${feeding.amountMl ?? 0} ml - Waktu: ${feeding.startTime.toLocal()}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    if (feeding.id != null) {
                      await ref
                          .read(feedingListProvider(widget.childId).notifier)
                          .deleteFeeding(feeding.id!);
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
        onPressed: () => _showAddFeedingModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  // Fungsi untuk menampilkan modal tambah data feeding sederhana
  void _showAddFeedingModal(BuildContext context, WidgetRef ref) {
    final TextEditingController amountController = TextEditingController();
    String selectedType = 'bottle';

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
          chno: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tambah Catatan Feeding',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah (ml)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountController.text) ?? 0.0;
                  final newFeeding = FeedingModel(
                    childId: widget.childId,
                    feedingType: selectedType,
                    amountMl: amount,
                    startTime: DateTime.now(),
                  );

                  final success = await ref
                      .read(feedingListProvider(widget.childId).notifier)
                      .addFeeding(newFeeding);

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