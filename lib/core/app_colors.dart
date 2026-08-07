import 'package:flutter/material.dart';

/// All colors are centralized here so they're easy to change later
/// without needing to grep the whole project.
///
/// Palette concept: "Nightlight Nursery" — a calm lavender-plum base with a
/// warm apricot glow, built for a screen parents open in a dim room at
/// 2am. Swapped out the old cyan/white combo, which read more like a kids'
/// water-park app than a caregiving tool.
class AppColors {
  AppColors._();

  /// Base brand color — dusty lavender-plum. Calm and trustworthy rather
  /// than "baby blue" or candy-bright.
  static const Color primary = Color(0xFF7C6FA8);

  /// Deeper shade of [primary], used for gradients, pressed states and
  /// text that needs a bit more contrast than the base brand color.
  static const Color primaryDark = Color(0xFF5B4E82);

  /// Warm apricot "nightlight glow" accent — used sparingly for highlights,
  /// stars, and the signature glow behind the auth logo.
  static const Color glow = Color(0xFFF2A365);

  /// Deeper apricot, for glow gradients.
  static const Color glowDeep = Color(0xFFE8875A);

  /// Gradient background used on almost every screen.
  /// Soft lavender-white wash instead of the old bright cyan.
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF6F1FC),
      Color(0xFFFFFFFF),
    ],
    stops: [0.0, 1.0],
  );

  static const Color textDark = Color(0xFF2E2A45);

  /// Muted secondary text / placeholders.
  static const Color mist = Color(0xFF9992B3);

  static const Color cardLight = Color(0xFFF1ECFA);
  static const Color star = Color(0xFFF2A365);
  static const Color danger = Color(0xFFE8615A);
  static const Color success = Color(0xFF4FAE8C);
}
