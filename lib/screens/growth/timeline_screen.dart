import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/timeline_provider.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  final String childId;

  const TimelineScreen({super.key, required this.childId});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  String _selectedCategory = 'All';
  String _selectedFilter = 'Today'; 
  
  DateTime? _fromDate;
  DateTime? _toDate;

  final List<String> _filterOptions = [
    'Today',
    'Yesterday',
    'Last 7 days',
    'Last 30 days',
    'Custom range',
  ];

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.purple,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
}

String _getDateHeaderLabel() {
  if (_selectedFilter == 'Custom range' && _fromDate != null && _toDate != null) {
    return '${_fromDate!.day.toString().padLeft(2, '0')}/${_fromDate!.month.toString().padLeft(2, '0')}/${_fromDate!.year} - ${_toDate!.day.toString().padLeft(2, '0')}/${_toDate!.month.toString().padLeft(2, '0')}/${_toDate!.year}';
  }
  return _selectedFilter;
}

  // Fungsi untuk mengelompokkan event berdasarkan tanggal
  Map<String, List<TimelineEvent>> _groupEventsByDate(List<TimelineEvent> events) {
    final Map<String, List<TimelineEvent>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (var event in events) {
      final eventDate = DateTime(event.createdAt.year, event.createdAt.month, event.createdAt.day);
      String key;

      if (eventDate == today) {
        key = 'Hari Ini';
      } else if (eventDate == yesterday) {
        key = 'Kemarin';
      } else {
        key = '${event.createdAt.day} ${_getMonthName(event.createdAt.month)} ${event.createdAt.year}';
      }

      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(event);
    }
    return grouped;
  }

  String _getMonthName(int month) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    const tealColor = Colors.purple;
    
    // Buat parameter filter untuk provider
    final filterParams = TimelineFilterParams(
      childId: widget.childId,
      filterType: _selectedFilter,
      fromDate: _fromDate,
      toDate: _toDate,
    );

    final timelineAsync = ref.watch(timelineProvider(filterParams));
    final dateText = _getDateHeaderLabel();

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(timelineProvider(filterParams).notifier).fetchEvents();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Dropdown Menu Pilihan Tanggal
            PopupMenuButton<String>(
              offset: const Offset(0, 50),
              onSelected: (String value) {
                setState(() {
                  _selectedFilter = value;
                  if (value != 'Custom range') {
                    _fromDate = null;
                    _toDate = null;
                  }
                });
              },
              itemBuilder: (BuildContext context) {
                return _filterOptions.map((String choice) {
                  return PopupMenuItem<String>(
                    value: choice,
                    child: Text(
                      choice,
                      style: TextStyle(
                        fontWeight: _selectedFilter == choice ? FontWeight.bold : FontWeight.normal,
                        color: _selectedFilter == choice ? tealColor : Colors.black87,
                      ),
                    ),
                  );
                }).toList();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: tealColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),

            // 2. Kotak "From" dan "To" Muncul Jika Memilih "Custom range"
            if (_selectedFilter == 'Custom range') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _selectDate(context, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('From', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text(
                                  _fromDate == null ? 'mm/dd/yyyy' : '${_fromDate!.month}/${_fromDate!.day}/${_fromDate!.year}',
                                  style: TextStyle(fontSize: 12, color: _fromDate == null ? Colors.grey : Colors.black87, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            const Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _selectDate(context, false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('To', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                const SizedBox(height: 2),
                                Text(
                                  _toDate == null ? 'mm/dd/yyyy' : '${_toDate!.month}/${_toDate!.day}/${_toDate!.year}',
                                  style: TextStyle(fontSize: 12, color: _toDate == null ? Colors.grey : Colors.black87, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            const Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 14),

            // 3. Baris Filter Kategori (Chips)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    _buildFilterChip(label: 'All', icon: Icons.phone_iphone, isSelected: _selectedCategory == 'All'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Feeding', icon: Icons.local_drink_outlined, isSelected: _selectedCategory == 'Feeding'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Breastfeeding', icon: Icons.face, isSelected: _selectedCategory == 'Breastfeeding'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Sleep', icon: Icons.bedtime_outlined, isSelected: _selectedCategory == 'Sleep'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Diaper', icon: Icons.child_care, isSelected: _selectedCategory == 'Diaper'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Medication', icon: Icons.medical_services_outlined, isSelected: _selectedCategory == 'Medication'),
                    const SizedBox(width: 8),
                    _buildFilterChip(label: 'Growth', icon: Icons.show_chart, isSelected: _selectedCategory == 'Growth'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 4. Header Info & Total Events dari Database dengan Grouping
            timelineAsync.when(
              data: (events) {
                final filteredEvents = _selectedCategory == 'All'
                    ? events
                    : events.where((e) => e.category.toLowerCase() == _selectedCategory.toLowerCase()).toList();

                final groupedEvents = _groupEventsByDate(filteredEvents);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircleAvatar(radius: 3, backgroundColor: tealColor),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dateText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${filteredEvents.length} events',
                          style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Divider(color: Colors.grey.shade200, thickness: 1),
                    const SizedBox(height: 8),

                    // List Timeline Item berdasarkan Group Tanggal
                    if (filteredEvents.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text('Belum ada aktivitas yang tercatat pada periode dan kategori ini.', 
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 12)
                          ),
                        ),
                      )
                    else
                      ...groupedEvents.entries.map((entry) {
                        final dateGroupTitle = entry.key;
                        final dateEvents = entry.value;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Row(
                                children: [
                                  const Text('● ', style: TextStyle(color: tealColor, fontSize: 10)),
                                  Text(
                                    dateGroupTitle,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: tealColor),
                                  ),
                                ],
                              ),
                            ),
                            ...dateEvents.map((event) => _buildTimelineItem(
                                  time: event.time,
                                  title: event.title,
                                  subtitle: event.subtitle,
                                  icon: _getIconForCategory(event.category),
                                  cardColor: _getColorForCategory(event.category),
                                  iconColor: _getIconColorForCategory(event.category),
                                )),
                            const SizedBox(height: 8),
                          ],
                        );
                      }),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(child: CircularProgressIndicator(color: tealColor)),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Column(
                    children: [
                      const Text('Gagal memuat aktivitas', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text('Periksa koneksi internet dan coba lagi.', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: tealColor),
                        onPressed: () => ref.refresh(timelineProvider(filterParams)),
                        child: const Text('Coba Lagi', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({required String label, required IconData icon, required bool isSelected}) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.purple : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.purple : Colors.grey.shade200),
          boxShadow: isSelected
              ? [BoxShadow(color: Colors.purple.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2))]
              : [],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'sleep':
        return Icons.bedtime_outlined;
      case 'feeding':
        return Icons.local_drink_outlined;
      case 'breastfeeding':
        return Icons.face;
      case 'diaper':
        return Icons.child_care;
      case 'medication':
        return Icons.medical_services_outlined;
      case 'growth':
        return Icons.show_chart;
      default:
        return Icons.event_note;
    }
  }

  Color _getColorForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'sleep':
        return Colors.blue.shade50.withValues(alpha: 0.6);
      case 'feeding':
        return Colors.pink.shade50.withValues(alpha: 0.5);
      case 'breastfeeding':
        return Colors.purple.shade50.withValues(alpha: 0.5);
      case 'diaper':
        return Colors.amber.shade50.withValues(alpha: 0.6);
      case 'medication':
        return Colors.red.shade50.withValues(alpha: 0.5);
      case 'growth':
        return Colors.purple.shade50.withValues(alpha: 0.6);
      default:
        return Colors.grey.shade100;
    }
  }

  Color _getIconColorForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'sleep':
        return Colors.blue.shade300;
      case 'feeding':
        return Colors.pink.shade300;
      case 'breastfeeding':
        return Colors.purple.shade300;
      case 'diaper':
        return Colors.amber.shade700;
      case 'medication':
        return Colors.red.shade400;
      case 'growth':
        return Colors.purple.shade400;
      default:
        return Colors.grey.shade600;
    }
  }

  Widget _buildTimelineItem({
    required String time,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color cardColor,
    required Color iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 55,
            child: Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Text(
                time,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: iconColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}