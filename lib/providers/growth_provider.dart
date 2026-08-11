import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/growth_model.dart';

final growthListProvider = FutureProvider.family<List<GrowthModel>, String>((ref, childId) async {
  final supabase = Supabase.instance.client;
  final response = await supabase
      .from('growth_logs') // Menggunakan nama tabel yang benar dari Supabase Anda
      .select()
      .eq('child_id', childId)
      .order('logged_date', ascending: false);

  return (response as List).map((data) => GrowthModel.fromJson(data)).toList();
});