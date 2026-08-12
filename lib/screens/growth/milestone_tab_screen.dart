import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'growth_development_screen.dart';

class MilestoneTabScreen extends ConsumerStatefulWidget {
  final String childId;
  const MilestoneTabScreen({super.key, required this.childId});

  @override
  ConsumerState<MilestoneTabScreen> createState() => _MilestoneTabScreenState();
}

class _MilestoneTabScreenState extends ConsumerState<MilestoneTabScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isLoading = true;

  // Struktur data milestone awal
  final List<Map<String, dynamic>> _milestoneCategories = [
    {
      'category': '0 - 6 Months (Infancy)',
      'items': [
        {'title': 'Lifts head when on tummy', 'status': MilestoneStatus.comingUp},
        {'title': 'Holds head steady', 'status': MilestoneStatus.comingUp},
        {'title': 'Rolling over (tummy to back)', 'status': MilestoneStatus.comingUp},
        {'title': 'Rolling over (back to tummy)', 'status': MilestoneStatus.comingUp},
        {'title': 'Sitting with support', 'status': MilestoneStatus.comingUp},
      ],
    },
    {
      'category': '6 - 12 Months (Sitting & Crawling)',
      'items': [
        {'title': 'Sitting without support', 'status': MilestoneStatus.comingUp},
        {'title': 'Pulling to stand', 'status': MilestoneStatus.comingUp},
        {'title': 'Crawling on hands and knees', 'status': MilestoneStatus.comingUp},
        {'title': 'Cruising along furniture', 'status': MilestoneStatus.comingUp},
      ],
    },
    {
      'category': '1 - 2 Years (Toddler)',
      'items': [
        {'title': 'Walking independently', 'status': MilestoneStatus.comingUp},
        {'title': 'Drinking from a cup', 'status': MilestoneStatus.comingUp},
        {'title': 'Saying first simple words', 'status': MilestoneStatus.comingUp},
        {'title': 'Scribbling with a crayon', 'status': MilestoneStatus.comingUp},
      ],
    },
    {
      'category': '2 - 3 Years (Early Childhood)',
      'items': [
        {'title': 'Running and jumping in place', 'status': MilestoneStatus.comingUp},
        {'title': 'Climbing stairs alternating feet', 'status': MilestoneStatus.comingUp},
        {'title': 'Speaking in short sentences', 'status': MilestoneStatus.comingUp},
        {'title': 'Using toilet during day', 'status': MilestoneStatus.comingUp},
      ],
    },
    {
      'category': '3 - 5 Years (Preschool)',
      'items': [
        {'title': 'Riding a tricycle', 'status': MilestoneStatus.comingUp},
        {'title': 'Drawing a circle or cross shape', 'status': MilestoneStatus.comingUp},
        {'title': 'Telling stories and conversing well', 'status': MilestoneStatus.comingUp},
        {'title': 'Dressing and undressing independently', 'status': MilestoneStatus.comingUp},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchMilestonesFromSupabase();
  }

  // Ambil data status dari Supabase berdasarkan childId
  Future<void> _fetchMilestonesFromSupabase() async {
    try {
      final response = await _supabase
          .from('child_milestones')
          .select()
          .eq('child_id', widget.childId);

      if (response.isNotEmpty) {
        setState(() {
          for (var dbRow in response) {
            String title = dbRow['milestone_title'];
            String statusStr = dbRow['status'];
            MilestoneStatus status = _stringToStatus(statusStr);

            // Cocokkan dengan data lokal lalu perbarui
            for (var category in _milestoneCategories) {
              for (var item in category['items']) {
                if (item['title'] == title) {
                  item['status'] = status;
                }
              }
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error fetching milestones: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Simpan/Perbarui status ke Supabase ketika diklik user
  Future<void> _updateMilestoneStatus(int categoryIndex, int itemIndex) async {
    final current = _milestoneCategories[categoryIndex]['items'][itemIndex]['status'] as MilestoneStatus;
    MilestoneStatus nextStatus;

    if (current == MilestoneStatus.comingUp) {
      nextStatus = MilestoneStatus.workingOnIt;
    } else if (current == MilestoneStatus.workingOnIt) {
      nextStatus = MilestoneStatus.achieved;
    } else {
      nextStatus = MilestoneStatus.comingUp;
    }

    // Update state lokal secara instan (optimistic update)
    setState(() {
      _milestoneCategories[categoryIndex]['items'][itemIndex]['status'] = nextStatus;
    });

    String title = _milestoneCategories[categoryIndex]['items'][itemIndex]['title'];

    try {
      // Simpan ke Supabase menggunakan upsert (berdasarkan kombinasi child_id & milestone_title)
      await _supabase.from('child_milestones').upsert({
        'child_id': widget.childId,
        'milestone_title': title,
        'status': nextStatus.name, // Menyimpan string 'achieved', 'workingOnIt', 'comingUp'
      }, onConflict: 'child_id,milestone_title');
    } catch (e) {
      debugPrint('Error saving milestone: $e');
    }
  }

  MilestoneStatus _stringToStatus(String val) {
    switch (val) {
      case 'achieved':
        return MilestoneStatus.achieved;
      case 'workingOnIt':
        return MilestoneStatus.workingOnIt;
      default:
        return MilestoneStatus.comingUp;
    }
  }

  @override
  Widget build(BuildContext context) {
    final childAsync = ref.watch(childDetailProvider(widget.childId));
    final childName = childAsync.when(
      data: (data) => data?['name'] ?? 'Mia',
      loading: () => 'Mia',
      error: (_, __) => 'Mia',
    );

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.orange));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Status Milestone On Track
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color.fromARGB(255, 255, 184, 31), Color.fromARGB(255, 241, 147, 14)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text('👶', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Baby $childName',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Milestones on track up to 5 Years',
                      style: TextStyle(fontSize: 10, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Keterangan Status Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              _StatusLegend(icon: Icons.check_box, color: Colors.orange, label: 'Achieved'),
              _StatusLegend(icon: Icons.track_changes, color: Colors.orange, label: 'Working on it'),
              _StatusLegend(icon: Icons.hourglass_empty, color: Colors.grey, label: 'Coming up'),
            ],
          ),
          const SizedBox(height: 12),

          // Render Kategori Milestone Berdasarkan Usia
          ..._milestoneCategories.asMap().entries.map((catEntry) {
            int catIndex = catEntry.key;
            var catData = catEntry.value;
            List items = catData['items'];

            int achievedInCat = items.where((m) => m['status'] == MilestoneStatus.achieved).length;
            int totalInCat = items.length;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50.withOpacity(0.4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.shade200, width: 1),
              ),
              child: ExpansionTile(
                initiallyExpanded: catIndex == 0,
                title: Text(
                  '${catData['category']} ($achievedInCat/$totalInCat)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    child: Column(
                      children: items.asMap().entries.map((itemEntry) {
                        int itemIndex = itemEntry.key;
                        var item = itemEntry.value;
                        return InkWell(
                          onTap: () => _updateMilestoneStatus(catIndex, itemIndex),
                          child: _MilestoneItem(
                            title: item['title'],
                            status: item['status'],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

enum MilestoneStatus { achieved, workingOnIt, comingUp }

class _StatusLegend extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _StatusLegend({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _MilestoneItem extends StatelessWidget {
  final String title;
  final MilestoneStatus status;

  const _MilestoneItem({required this.title, required this.status});

  @override
  Widget build(BuildContext context) {
    Color borderColor;
    Color bgColor;
    Widget statusBadge;

    switch (status) {
      case MilestoneStatus.achieved:
        borderColor = Colors.orange.shade300;
        bgColor = Colors.orange.shade50;
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: Colors.orange.shade200, borderRadius: BorderRadius.circular(10)),
          child: const Text('Achieved', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white)),
        );
        break;
      case MilestoneStatus.workingOnIt:
        borderColor = Colors.orange.shade300;
        bgColor = Colors.orange.shade50;
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: Colors.orange.shade300, borderRadius: BorderRadius.circular(10)),
          child: const Text('Working on it', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white)),
        );
        break;
      case MilestoneStatus.comingUp:
        borderColor = Colors.grey.shade300;
        bgColor = Colors.white;
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(10)),
          child: const Text('Coming up', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
        );
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          Icon(
            status == MilestoneStatus.achieved
                ? Icons.check_box
                : status == MilestoneStatus.workingOnIt
                    ? Icons.track_changes
                    : Icons.hourglass_empty,
            size: 16,
            color: status == MilestoneStatus.achieved
                ? Colors.orange
                : status == MilestoneStatus.workingOnIt
                    ? Colors.orange
                    : Colors.grey,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2D3142)),
            ),
          ),
          statusBadge,
        ],
      ),
    );
  }
}