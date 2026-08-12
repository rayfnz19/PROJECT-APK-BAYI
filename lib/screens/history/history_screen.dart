import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/history_model.dart';
import '../../providers/history_provider.dart';

// 1. Buat Provider baru untuk menampung tanggal yang sedang dipilih (Default-nya null / tampil semua)
final selectedDateProvider = StateProvider.autoDispose<DateTime?>((ref) => null);

class HistoryScreen extends ConsumerWidget {
  final String childId;

  const HistoryScreen({super.key, required this.childId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(babyHistoryProvider(childId));
    final selectedFilter = ref.watch(historyFilterProvider);
    final selectedDate = ref.watch(selectedDateProvider); // Ambil state tanggal yang dipilih

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('History 📋', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        actions: [
          // 2. Tombol Ikon Kalender untuk Filter Tanggal
          IconButton(
            icon: Icon(
              Icons.calendar_today,
              color: selectedDate != null ? Colors.pink[800] : Colors.grey[700],
            ),
            tooltip: 'Filter Tanggal',
            onPressed: () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              
              // Simpan tanggal yang dipilih ke provider
              ref.read(selectedDateProvider.notifier).state = picked;
            },
          ),
          // Tombol Reset Filter Tanggal (Muncul jika tanggal sedang aktif dipilih)
          if (selectedDate != null)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Reset Tanggal',
              onPressed: () {
                ref.read(selectedDateProvider.notifier).state = null;
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.between,
              children: [
                const Text(
                  'All your baby logs',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                // Indikator teks tanggal aktif
                if (selectedDate != null)
                  Text(
                    'Tanggal: ${DateFormat('dd MMM yyyy').format(selectedDate)}',
                    style: TextStyle(
                      color: Colors.pink[800],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          // Filter Chips Horizontal (Kategori)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: LogCategory.values.map((category) {
                final isSelected = selectedFilter == category;
                final label = category == LogCategory.all 
                    ? 'All' 
                    : category.name[0].toUpperCase() + category.name.substring(1);

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    selectedColor: Colors.pink[100],
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.pink[800] : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (selected) {
                      ref.read(historyFilterProvider.notifier).state = category;
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Daftar History
          Expanded(
            child: historyAsync.when(
              data: (logs) {
                // 3. Filter logs berdasarkan Kategori DAN Tanggal yang dipilih
                final filteredLogs = logs.where((log) {
                  // Cek filter kategori
                  final matchesCategory = selectedFilter == LogCategory.all || log.category == selectedFilter;
                  
                  // Cek filter tanggal (jika tanggal dipilih)
                  bool matchesDate = true;
                  if (selectedDate != null) {
                    matchesDate = log.timestamp.year == selectedDate.year &&
                                  log.timestamp.month == selectedDate.month &&
                                  log.timestamp.day == selectedDate.day;
                  }

                  return matchesCategory && matchesDate;
                }).toList();

                if (filteredLogs.isEmpty) {
                  return const Center(
                    child: Text('No activity logs found for this date.', style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    final timeFormatted = DateFormat('hh:mm a').format(log.timestamp);

                    return Material(
                      color: Colors.transparent,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: log.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white,
                              child: Icon(log.icon, color: log.color),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: log.color.withValues(alpha: 0.9),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    log.subtitle,
                                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  timeFormatted,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 4),
                                // Menampilkan tanggal kecil di list agar jelas
                                Text(
                                  DateFormat('dd/MM/yyyy').format(log.timestamp),
                                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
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
    );
  }
}