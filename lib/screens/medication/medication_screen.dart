import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/medication_model.dart';
import '../../providers/medication_provider.dart';

class MedicationScreen extends ConsumerStatefulWidget {
  final String childId;

  const MedicationScreen({Key? key, required this.childId}) : super(key: key);

  @override
  ConsumerState<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends ConsumerState<MedicationScreen> {
  @override
  Widget build(BuildContext context) {
    // Memantau state medication list berdasarkan childId
    final medicationAsync = ref.watch(medicationListProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Obat & Vitamin (Medication)'),
      ),
      body: medicationAsync.when(
        data: (medications) {
          if (medications.isEmpty) {
            return const Center(
              child: Text('Belum ada catatan medication. Silakan tambahkan!'),
            );
          }
          return ListView.builder(
            itemCount: medications.length,
            itemBuilder: (context, index) {
              final item = medications[index];
              return ListTile(
                leading: const Icon(Icons.medical_services, color: Colors.teal),
                title: Text('Obat: ${item.medicineName}'),
                subtitle: Text('Dosis: ${item.dosage} - Waktu: ${item.loggedTime.toLocal()}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    if (item.id != null) {
                      await ref
                          .read(medicationListProvider(widget.childId).notifier)
                          .deleteMedication(item.id!);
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
        onPressed: () => _showAddMedicationModal(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  // Fungsi untuk menampilkan modal tambah data medication
  void _showAddMedicationModal(BuildContext context, WidgetRef ref) {
    final TextEditingController medicineController = TextEditingController();
    final TextEditingController dosageController = TextEditingController();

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
                'Tambah Catatan Medication',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: medicineController,
                decoration: const InputDecoration(
                  labelText: 'Nama Obat / Vitamin',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dosageController,
                decoration: const InputDecoration(
                  labelText: 'Dosis (Contoh: 5 ml / 1 tetes)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final newEntry = MedicationModel(
                    childId: widget.childId,
                    medicineName: medicineController.text.trim(),
                    dosage: dosageController.text.trim(),
                    loggedTime: DateTime.now(),
                  );

                  final success = await ref
                      .read(medicationListProvider(widget.childId).notifier)
                      .addMedication(newEntry);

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