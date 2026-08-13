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
  
  int _selectedCategoryIndex = 0;
  bool _hasInitializedAge = false;

  // Controller untuk mengontrol posisi scroll horizontal tombol filter
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _milestoneCategories = [
    {
      'category': '0 - 6 Months (Infancy)',
      'shortName': '0-6 Mos',
      'items': [
        {'title': 'Lifts head when on tummy', 'isAchieved': false},
        {'title': 'Holds head steady', 'isAchieved': false},
        {'title': 'Rolling over (tummy to back)', 'isAchieved': false},
        {'title': 'Rolling over (back to tummy)', 'isAchieved': false},
        {'title': 'Sitting with support', 'isAchieved': false},
      ],
    },
    {
      'category': '6 - 12 Months (Sitting & Crawling)',
      'shortName': '6-12 Mos',
      'items': [
        {'title': 'Sitting without support', 'isAchieved': false},
        {'title': 'Pulling to stand', 'isAchieved': false},
        {'title': 'Crawling on hands and knees', 'isAchieved': false},
        {'title': 'Cruising along furniture', 'isAchieved': false},
      ],
    },
    {
      'category': '1 - 2 Years (Toddler)',
      'shortName': '1-2 Years',
      'items': [
        {'title': 'Walking independently', 'isAchieved': false},
        {'title': 'Drinking from a cup', 'isAchieved': false},
        {'title': 'Saying first simple words', 'isAchieved': false},
        {'title': 'Scribbling with a crayon', 'isAchieved': false},
      ],
    },
    {
      'category': '2 - 3 Years (Early Childhood)',
      'shortName': '2-3 Years',
      'items': [
        {'title': 'Running and jumping in place', 'isAchieved': false},
        {'title': 'Climbing stairs alternating feet', 'isAchieved': false},
        {'title': 'Speaking in short sentences', 'isAchieved': false},
        {'title': 'Using toilet during day', 'isAchieved': false},
      ],
    },
    {
      'category': '3 - 5 Years (Preschool)',
      'shortName': '3-5 Years',
      'items': [
        {'title': 'Riding a tricycle', 'isAchieved': false},
        {'title': 'Drawing a circle or cross shape', 'isAchieved': false},
        {'title': 'Telling stories and conversing well', 'isAchieved': false},
        {'title': 'Dressing and undressing independently', 'isAchieved': false},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _hasInitializedAge = false;
    _fetchMilestonesFromSupabase();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Fungsi untuk otomatis scroll ke kategori yang aktif agar berada di posisi ideal
  void _scrollToSelectedCategory(int index, double itemWidth) {
    if (!_scrollController.hasClients) return;
    
    // Geser agar item yang dipilih mendekati posisi tengah/terlihat jelas
    double targetOffset = (index - 1) * (itemWidth + 8);
    if (targetOffset < 0) targetOffset = 0;
    
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _calculateCategoryByAge(int ageInMonths, double itemWidth) {
    if (_hasInitializedAge) return; 

    int targetIndex = 0;
    if (ageInMonths <= 6) {
      targetIndex = 0;
    } else if (ageInMonths <= 12) {
      targetIndex = 1;
    } else if (ageInMonths <= 24) {
      targetIndex = 2;
    } else if (ageInMonths <= 36) {
      targetIndex = 3;
    } else {
      targetIndex = 4;
    }

    setState(() {
      _selectedCategoryIndex = targetIndex;
      _hasInitializedAge = true;
    });

    // Panggil scroll otomatis setelah frame selesai dirender
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelectedCategory(targetIndex, itemWidth);
    });
  }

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
            dynamic rawStatus = dbRow['status'];
            bool achieved = false;
            
            if (rawStatus is bool) {
              achieved = rawStatus;
            } else if (rawStatus is String) {
              achieved = rawStatus == 'achieved' || rawStatus == 'true';
            }

            for (var category in _milestoneCategories) {
              for (var item in category['items']) {
                if (item['title'] == title) {
                  item['isAchieved'] = achieved;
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

  Future<void> _updateMilestoneStatus(int categoryIndex, int itemIndex) async {
    final currentStatus = _milestoneCategories[categoryIndex]['items'][itemIndex]['isAchieved'] as bool;
    final nextStatus = !currentStatus;

    setState(() {
      _milestoneCategories[categoryIndex]['items'][itemIndex]['isAchieved'] = nextStatus;
    });

    String title = _milestoneCategories[categoryIndex]['items'][itemIndex]['title'];

    try {
      await _supabase.from('child_milestones').upsert({
        'child_id': widget.childId,
        'milestone_title': title,
        'status': nextStatus ? 'achieved' : 'comingUp',
      }, onConflict: 'child_id,milestone_title');
    } catch (e) {
      debugPrint('Error saving milestone: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final childAsync = ref.watch(childDetailProvider(widget.childId));
    
    final screenWidth = MediaQuery.of(context).size.width;
    final availableWidth = screenWidth - 24; 
    final itemWidth = availableWidth / 3.2; // Memastikan pas 3 item terlihat di layar

    childAsync.whenData((data) {
      if (data != null && data['birth_date'] != null && !_hasInitializedAge) {
        DateTime birthDate = DateTime.parse(data['birth_date']);
        int ageInMonths = DateTime.now().difference(birthDate).inDays ~/ 30;
        _calculateCategoryByAge(ageInMonths, itemWidth);
      }
    });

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
          const SizedBox(height: 12),

          // Tombol Filter Kategori dengan ScrollController otomatis
          SizedBox(
            height: 38,
            child: ListView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              children: _milestoneCategories.asMap().entries.map((entry) {
                int catIndex = entry.key;
                var catData = entry.value;
                bool isSelected = _selectedCategoryIndex == catIndex;

                return Container(
                  width: itemWidth,
                  margin: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: isSelected ? Colors.orange.shade400 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategoryIndex = catIndex;
                          _hasInitializedAge = true;
                        });
                        _scrollToSelectedCategory(catIndex, itemWidth);
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            catData['shortName'],
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Menampilkan Kategori Milestone yang sedang aktif/dipilih
          Builder(
            builder: (BuildContext context) {
              var catData = _milestoneCategories[_selectedCategoryIndex];
              List items = catData['items'];
              int achievedInCat = items.where((m) => m['isAchieved'] == true).length;
              int totalInCat = items.length;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.shade200, width: 1),
                ),
                child: ExpansionTile(
                  key: Key('category_tile_$_selectedCategoryIndex'),
                  initiallyExpanded: true,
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
                          bool isAchieved = item['isAchieved'];

                          return InkWell(
                            onTap: () => _updateMilestoneStatus(_selectedCategoryIndex, itemIndex),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: isAchieved ? Colors.orange.shade50 : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isAchieved ? Colors.orange.shade300 : Colors.grey.shade300, 
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isAchieved ? Icons.check_box : Icons.check_box_outline_blank,
                                    size: 18,
                                    color: isAchieved ? Colors.orange : Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item['title'],
                                      style: TextStyle(
                                        fontSize: 11, 
                                        fontWeight: FontWeight.w600, 
                                        color: isAchieved ? Colors.orange.shade900 : const Color(0xFF2D3142),
                                        decoration: isAchieved ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}