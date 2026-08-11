import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/history_model.dart';
import '../../providers/history_provider.dart';

final selectedDateProvider = StateProvider.autoDispose<DateTime?>((ref) => null);

class HistoryScreen extends ConsumerWidget {
  final String childId;

  const HistoryScreen({super.key, required this.childId});

  String _formatLogDetails(HistoryModel log) {
    if (log.category == LogCategory.sleep) {
      if (log.startTime != null && log.endTime != null) {
        final timeFormat = DateFormat('HH:mm');
        return 'Tidur dari jam ${timeFormat.format(log.startTime!)} s/d ${timeFormat.format(log.endTime!)}';
      }
    }
    return log.subtitle;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(babyHistoryProvider(childId));
    final selectedFilter = ref.watch(historyFilterProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    const purpleThemeColor = Colors.purple;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: purpleThemeColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: const [
            Icon(Icons.history_rounded, color: purpleThemeColor),
            SizedBox(width: 8),
            Text(
              'History',
              style: TextStyle(
                color: purpleThemeColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.calendar_today,
              color: selectedDate != null ? purpleThemeColor : Colors.grey[700],
            ),
            tooltip: 'Filter Tanggal',
            onPressed: () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              
              ref.read(selectedDateProvider.notifier).state = picked;
            },
          ),
          if (selectedDate != null)
            IconButton(
              icon: const Icon(Icons.close, color: purpleThemeColor),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'All your baby activity logs',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                if (selectedDate != null)
                  Text(
                    'Tanggal: ${DateFormat('dd MMM yyyy').format(selectedDate)}',
                    style: const TextStyle(
                      color: purpleThemeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            child: SizedBox(
              height: 45,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: LogCategory.values.length,
                itemBuilder: (context, index) {
                  final category = LogCategory.values[index];
                  final isSelected = selectedFilter == category;
                  final label = category == LogCategory.all 
                      ? 'All' 
                      : category.name[0].toUpperCase() + category.name.substring(1);

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: InkWell(
                      onTap: () {
                        ref.read(historyFilterProvider.notifier).state = category;
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? purpleThemeColor : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? purpleThemeColor : Colors.grey.shade300,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isSelected) ...[
                              const Icon(Icons.check, size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              label,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: historyAsync.when(
              data: (logs) {
                final filteredLogs = logs.where((log) {
                  final matchesCategory = selectedFilter == LogCategory.all || log.category == selectedFilter;
                  
                  bool matchesDate = true;
                  if (selectedDate != null) {
                    matchesDate = log.timestamp.year == selectedDate.year &&
                                  log.timestamp.month == selectedDate.month &&
                                  log.timestamp.day == selectedDate.day;
                  }

                  return matchesCategory && matchesDate;
                }).toList();

                if (filteredLogs.isEmpty) {
                  return const Center(child: Text('No activity logs found for this filter/date.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    final timeFormatted = DateFormat('dd MMM yyyy, hh:mm a').format(log.timestamp);
                    final subtitleText = _formatLogDetails(log);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withValues(alpha: 0.05),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            // Aksi klik item history jika ada
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: log.color.withValues(alpha: 0.15),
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
                                          color: log.color,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitleText,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        timeFormatted,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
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