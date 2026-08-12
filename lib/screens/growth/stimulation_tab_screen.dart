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
  int _selectedAge = 1; // Diubah otomatis terbuka ke 1 tahun

  // Data aktivitas stimulasi lengkap dari usia 1 hingga 5 tahun
  final Map<int, List<Map<String, String>>> _stimulationData = {
    1: [
      {
        'title': 'Bermain Cilukba (Peek-a-boo)',
        'category': 'Kognitif & Sosial',
        'desc': 'Melatih konsep objek permanen dan interaksi sosial awal.'
      },
      {
        'title': 'Meraih Mainan',
        'category': 'Motorik Kasar',
        'desc': 'Letakkan mainan di dekat bayi untuk merangsang koordinasi tangan dan mata.'
      },
    ],
    2: [
      {
        'title': 'Menyusun Balok Susun',
        'category': 'Motorik Halus',
        'desc': 'Membantu anak melatih ketrampilan tangan dan pengenalan bentuk.'
      },
      {
        'title': 'Bernyanyi dan Menunjuk Anggota Tubuh',
        'category': 'Bahasa & Sensorik',
        'desc': 'Mengajak anak mengenali bagian tubuh melalui lagu interaktif.'
      },
    ],
    3: [
      {
        'title': 'Bermain Puzzle Sederhana (3-4 keping)',
        'category': 'Kognitif',
        'desc': 'Melatih kemampuan pemecahan masalah dan konsentrasi anak usia 3 tahun.'
      },
      {
        'title': 'Melompat di Tempat dengan Dua Kaki',
        'category': 'Motorik Kasar',
        'desc': 'Membantu memperkuat otot kaki dan keseimbangan tubuh.'
      },
      {
        'title': 'Belajar Mengenal Warna Dasar',
        'category': 'Bahasa & Kognitif',
        'desc': 'Gunakan bola atau mainan berwarna merah, biru, dan kuning untuk dikenalkan.'
      },
    ],
    4: [
      {
        'title': 'Menggunting Kertas dengan Pola Garis',
        'category': 'Motorik Halus',
        'desc': 'Melatih koordinasi motorik halus menggunakan gunting khusus anak.'
      },
      {
        'title': 'Bermain Peran (Role Play / Masak-masakan)',
        'category': 'Sosial & Emosional',
        'desc': 'Merangsang imajinasi, kreativitas, dan kemampuan bersosialisasi.'
      },
      {
        'title': 'Menghitung Benda Sehari-hari (1 sampai 10)',
        'category': 'Kognitif',
        'desc': 'Mengajak anak menghitung mainan atau buah secara bersama-sama.'
      },
    ],
    5: [
      {
        'title': 'Menulis Nama Sendiri atau Menggambar Bentuk',
        'category': 'Motorik Halus & Pra-Akademik',
        'desc': 'Melatih kekuatan tangan memegang pensil dan pengenalan huruf.'
      },
      {
        'title': 'Permainan Kelompok yang Mengikuti Aturan',
        'category': 'Sosial & Emosional',
        'desc': 'Belajar bergiliran, berbagi, dan memahami aturan permainan sederhana.'
      },
      {
        'title': 'Melempar dan Menangkap Bola Besar',
        'category': 'Motorik Kasar',
        'desc': 'Meningkatkan refleks, ketepatan, dan koordinasi motorik keseluruhan.'
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    final childAsync = ref.watch(childDetailProvider(widget.childId));
    final childName = childAsync.when(
      data: (data) => data?['name'] ?? 'Mia',
      loading: () => 'Mia',
      error: (_, __) => 'Mia',
    );

    final currentActivities = _stimulationData[_selectedAge] ?? [];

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

          // Pilihan Usia (1 Thn - 5 Thn)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [1, 2, 3, 4, 5].map((age) {
                bool isSelected = _selectedAge == age;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$age Thn'),
                    selected: isSelected,
                    selectedColor: Colors.lightBlue.shade300,
                    backgroundColor: Colors.grey.shade200,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _selectedAge = age;
                      });
                    },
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
                child: Text('Belum ada rekomendasi aktivitas untuk usia ini.', style: TextStyle(color: Colors.grey, fontSize: 11)),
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
                      color: Colors.black.withOpacity(0.02),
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