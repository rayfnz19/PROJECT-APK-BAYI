import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../tracker/tracker_screen.dart';
import '../../providers/growth_provider.dart';
import '../../providers/navigation_providers.dart';
import 'add_child_screen.dart';

class SelectChildScreen extends ConsumerStatefulWidget {
  const SelectChildScreen({super.key});

  @override
  ConsumerState<SelectChildScreen> createState() => _SelectChildScreenState();
}

class _SelectChildScreenState extends ConsumerState<SelectChildScreen> {
  final supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _childrenFuture;

  @override
  void initState() {
    super.initState();
    _childrenFuture = _fetchChildren();
  }

  Future<List<Map<String, dynamic>>> _fetchChildren() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];

    final response = await supabase
        .from('children')
        .select()
        .eq('parent_id', user.id);
        
    return List<Map<String, dynamic>>.from(response);
  }

  void _refreshChildren() {
    setState(() {
      _childrenFuture = _fetchChildren();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Pilih Anak',
          style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _childrenFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.purple));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Terjadi kesalahan: ${snapshot.error}', textAlign: TextAlign.center),
              ),
            );
          }

          final children = snapshot.data ?? [];

          if (children.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.child_care_rounded,
                        size: 64,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Belum Ada Data Anak',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Silakan tambahkan data anak terlebih dahulu untuk mulai memantau tumbuh kembangnya.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AddChildScreen()),
                        );
                        if (result == true) {
                          _refreshChildren();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text(
                        'Tambah Data Anak',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: children.length,
            itemBuilder: (context, index) {
              final child = children[index];
              final childId = child['id'];
              final childName = child['name'] ?? 'Tanpa Nama';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: Colors.purple.withValues(alpha: 0.1),
                    child: const Icon(Icons.child_care, color: Colors.purple),
                  ),
                  title: Text(
                    childName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Ketuk untuk melihat tracker',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.purple),
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TrackerScreen(childId: childId),
                      ),
                    );
                    if (result == 'go_grow') {
                      ref.read(activeChildIdProvider.notifier).state = childId.toString();
                      ref.read(mainShellTabIndexProvider.notifier).state = 3;
                      ref.read(growthSubTabIndexProvider.notifier).state = 1;
                      ref.invalidate(growthListProvider(childId));
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}