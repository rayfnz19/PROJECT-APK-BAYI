import 'package:flutter/material.dart';

import '../core/router.dart' show SafeNavigation;

/// Tombol back yang SELALU muncul, gak kayak leading bawaan [AppBar] yang
/// otomatis hilang kalau `Navigator.canPop()` false - ini kejadian tiap
/// kali screen dibuka langsung tanpa lewat stack (mis. `/analysis/:jobId`
/// dari notifikasi, browser refresh, atau abis redirect dari '/login').
/// Selalu pakai `context.safePop()` (extension di core/router.dart): kalau
/// masih bisa pop ya di-pop biasa, kalau enggak baru `go(fallback)`.
class SafeBackButton extends StatelessWidget {
  const SafeBackButton({
    super.key,
    this.fallback = '/',
    this.color,
    this.tooltip = 'Back',
  });

  /// Ke mana `go()` kalau ternyata gak ada yang bisa di-pop.
  final String fallback;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      color: color,
      tooltip: tooltip,
      onPressed: () => context.safePop(fallback: fallback),
    );
  }
}

/// Drop-in pengganti `AppBar` biasa - otomatis pasang [SafeBackButton]
/// sebagai `leading`, jadi tiap screen baru gak perlu inget-inget lagi
/// buat nambahin sendiri. `automaticallyImplyLeading` SENGAJA selalu
/// false di sini, karena itu behavior GoRouter yang bikin tombol back
/// suka hilang di layar yang dibuka langsung/deep link.
///
/// Ganti tiap `AppBar(title: ...)` jadi `SafeAppBar(title: ...)` apa
/// adanya - parameter lain sama persis.
///
/// Screen yang emang gak butuh back (root tab di bottom nav: Home,
/// Translator, Profile) tetep pakai `AppBar` biasa, bukan ini.
class SafeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SafeAppBar({
    super.key,
    this.title,
    this.actions,
    this.fallback = '/',
    this.backgroundColor,
    this.elevation,
    this.centerTitle,
    this.bottom,
  });

  final Widget? title;
  final List<Widget>? actions;
  final String fallback;
  final Color? backgroundColor;
  final double? elevation;
  final bool? centerTitle;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title,
      actions: actions,
      backgroundColor: backgroundColor,
      elevation: elevation,
      centerTitle: centerTitle,
      bottom: bottom,
      automaticallyImplyLeading: false,
      leading: SafeBackButton(fallback: fallback),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );
}
