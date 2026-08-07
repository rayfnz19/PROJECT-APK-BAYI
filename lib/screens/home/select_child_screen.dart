import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../tracker/tracker_screen.dart'; 
import 'add_child_screen.dart';

class SelectChildScreen extends StatefulWidget {
  const SelectChildScreen({super.key});

  @override
  State<SelectChildScreen> createState() => _SelectChildScreenState();
}

class _SelectChildScreenState extends State<SelectChildScreen> {
  final supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _childrenFuture;

  @override
  void initState() {
    super.initState();
    _childrenFuture = _fetchChildren();
  }

  // Fungsi untuk mengambil data anak khusus milik user yang sedang login
  Future<List<Map<String, dynamic>>> _fetchChildren() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];

    final response = await supabase
        .from('children')
        .select()
        .eq('parent_id', user.id); // Filter data berdasarkan user login
        
    return List<Map<String, dynamic>>.from(response);
  }

  // Fungsi untuk memperbarui ulang data (refresh list)
  void _refreshChildren() {
    setState(() {
      _childrenFuture = _fetchChildren();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Anak')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _childrenFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final children = snapshot.data ?? [];

          if (children.isEmpty) {
            return const Center(
              child: Text('Belum ada data anak. Silakan klik tombol + di bawah.'),
            );
          }

          // Tampilkan daftar anak dalam bentuk list
          return ListView.builder(
            itemCount: children.length,
            itemBuilder: (context, index) {
              final child = children[index];
              final childId = child['id']; // UUID asli dari database
              final childName = child['name'] ?? 'Tanpa Nama';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.child_care)),
                  title: Text(childName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('ID: $childId'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // Ketika anak diklik, kirim UUID-nya ke TrackerScreen secara dinamis!
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TrackerScreen(childId: childId),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddChildScreen()),
          );

          // Jika berhasil menyimpan dari AddChildScreen, refresh list anak
          if (result == true) {
            _refreshChildren();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}