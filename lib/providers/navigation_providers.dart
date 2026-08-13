import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index tab pada bottom navigation bar di [MainShell]
/// (0=Home, 1=Translator, 2=Tracker/Pilih Anak, 3=Grow, 4=Profile).
final mainShellTabIndexProvider = StateProvider<int>((ref) => 0);

/// Index sub-tab di dalam tab Grow (0=Timeline, 1=Growth, 2=Milestone, 3=Stimulation).
final growthSubTabIndexProvider = StateProvider<int>((ref) => 0);

/// Child aktif yang ditampilkan di tab Grow. Diisi dari anak pertama saat
/// aplikasi dibuka, dan disinkronkan setelah user menyimpan data melalui
/// Tracker → Growth.
final activeChildIdProvider = StateProvider<String?>((ref) => null);
