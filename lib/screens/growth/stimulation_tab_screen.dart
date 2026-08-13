import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'growth_development_screen.dart';

class StimulationTabScreen extends ConsumerStatefulWidget {
  final String childId;
  const StimulationTabScreen({super.key, required this.childId});

  @override
  ConsumerState<StimulationTabScreen> createState() => _StimulationTabScreenState();
}

class _StimulationTabScreenState extends ConsumerState<StimulationTabScreen> {
  int _selectedAge = 1;

  // Data aktivitas stimulasi lengkap dari usia 1 hingga 5 tahun
  final Map<int, List<Map<String, String>>> _stimulationData = {
    1: [
      {
        'title': 'Bermain Cilukba (Peek-a-boo)',
        'category': 'Cognitive & Social',
        'desc': 'Practicing the concept of object permanence and early social interaction.'
      },
      {
        'title': 'Meraih Mainan (Reach and Grab)',
        'category': 'Gross Motor Skills',
        'desc': 'Place toys near the baby to stimulate hand-eye coordination.'
      },
    ],
    2: [
      {
        'title': 'Stacking Blocks',
        'category': 'Fine Motor Skills',
        'desc': 'Helping the child practice hand skills and shape recognition.'
      },
      {
        'title': 'Singing and Pointing to Body Parts',
        'category': 'Language and Sensory Processing',
        'desc': 'Helping children learn body parts through interactive songs..'
      },
    ],
    3: [
      {
        'title': 'Playing Simple Puzzles (3-4 pieces)',
        'category': 'Cognitive',
        'desc': 'Practicing problem-solving and concentration skills for 3-year-old children.'
      },
      {
        'title': 'Jumping in Place with Both Feet',
        'category': 'Gross Motor Skills',
        'desc': 'Helping the child practice jumping skills and balance.'
      },
      {
        'title': 'Learning Basic Colors',
        'category': 'Language and Cognitive',
        'desc': 'Use balls or toys in red, blue, and yellow colors for introduction.'
      },
    ],
    4: [
      {
        'title': 'Cutting Paper with Guided Lines',
        'category': 'Fine Motor Skills',
        'desc': 'Training fine motor coordination using child-safe scissors.'
      },
      {
        'title': 'Bermain Peran (Role Play / Masak-masakan)',
        'category': 'Social & Emotional',
        'desc': 'Stimulates imagination, creativity, and social skills.'
      },
      {
        'title': 'Counting Everyday Objects (1 to 10)',
        'category': 'Cognitive',
        'desc': 'Encouraging children to count toys or fruits together.'
      },
    ],
    5: [
      {
        'title': 'Writing Ones Own Name or Drawing Shapes',
        'category': 'Fine Motor Skills & Pra-Akademik',
        'desc': 'Train hand strength to hold a pencil and recognize letters.'
      },
      {
        'title': 'Rule-based group games',
        'category': 'Social & Emotional',
        'desc': 'Learning to take turns, share, and understand simple game rules.'
      },
      {
        'title': 'Throwing and Catching a Large Ball',
        'category': 'Gross Motor Skills',
        'desc': 'Improves reflexes, accuracy, and overall motor coordination.'
      },
    ],
  };

  void _calculateAgeFromBirthDate(String birthDateStr) {
    try {
      DateTime birthDate = DateTime.parse(birthDateStr);
      int ageInYears = DateTime.now().difference(birthDate).inDays ~/ 365;
      
      if (ageInYears < 1) {
        ageInYears = 1;
      } else if (ageInYears > 5) {
        ageInYears = 5;
      }

      if (_selectedAge != ageInYears) {
        setState(() {
          _selectedAge = ageInYears;
        });
      }
    } catch (e) {
      debugPrint('Error parsing birth date: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final childAsync = ref.watch(childDetailProvider(widget.childId));
    
    childAsync.whenData((data) {
      if (data != null && data['birth_date'] != null) {
        _calculateAgeFromBirthDate(data['birth_date']);
      }
    });

    final childName = childAsync.when(
      data: (data) => data?['name'] ?? 'Mia',
      loading: () => 'Mia',
      error: (_, __) => 'Mia',
    );

    final currentActivities = _stimulationData[_selectedAge] ?? [];

    // Menghitung lebar agar pas tepat 3 tombol terlihat dalam satu layar secara rapi
    final screenWidth = MediaQuery.of(context).size.width;
    final availableWidth = screenWidth - 24; // Padding kiri (12) + kanan (12)
    final itemWidth = (availableWidth - 16) / 3; // 2 celah spasi antar tombol masing-masing 8px

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Aktivitas
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00B4D8), Color(0xFF0077B6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text('💡', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activities for $childName',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Age-appropriate for $_selectedAge years',
                      style: const TextStyle(fontSize: 10, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Pilihan Usia: Tepat menampilkan 3 tombol di awal, dan bisa di-scroll untuk melihat tahun berikutnya
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [1, 2, 3, 4, 5].map((age) {
                bool isSelected = _selectedAge == age;
                return Container(
                  width: itemWidth,
                  margin: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: isSelected ? Colors.lightBlue.shade300 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedAge = age;
                        });
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Center(
                        child: Text(
                          '$age Year',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : Colors.black87,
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

          const Text(
            'RECOMMENDED FOR NOW',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.0),
          ),
          const SizedBox(height: 8),

          // Daftar Aktivitas Stimulasi
          if (currentActivities.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text('There are no activity recommendations for this age group yet.', style: TextStyle(color: Colors.grey, fontSize: 11)),
              ),
            )
          else
            ...currentActivities.map((activity) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.lightBlue.shade100, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.lightBlue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.lightbulb, size: 18, color: Colors.lightBlue),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  activity['title']!,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.lightBlue.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  activity['category']!,
                                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.lightBlue.shade700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            activity['desc']!,
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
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