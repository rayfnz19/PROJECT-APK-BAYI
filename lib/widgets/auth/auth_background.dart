import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

/// Signature background for the auth flow (login / register).
///
/// The idea: a parent opens this screen in a dim room at night. Instead of
/// the bright cyan gradient used elsewhere in the app, this is a soft
/// lavender wash with a warm "nightlight" glow drifting behind the content,
/// and a few faint stars scattered in the upper sky — quiet, not busy.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Nightlight glow, upper-left — the signature element.
          Positioned(
            top: -90,
            left: -70,
            child: _Glow(color: AppColors.primary.withValues(alpha: 0.28), size: 260),
          ),
          // Warm apricot glow, upper-right, smaller and offset so the two
          // blend rather than mirror each other.
          Positioned(
            top: -40,
            right: -60,
            child: _Glow(color: AppColors.glow.withValues(alpha: 0.24), size: 200),
          ),
          // A handful of faint stars, reusing the existing star asset so it
          // ties back to the rest of the app.
          const _ScatteredStars(),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;

  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

class _ScatteredStars extends StatelessWidget {
  const _ScatteredStars();

  static const _positions = [
    Offset(0.14, 0.08),
    Offset(0.82, 0.05),
    Offset(0.72, 0.16),
    Offset(0.30, 0.14),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              for (final p in _positions)
                Positioned(
                  left: constraints.maxWidth * p.dx,
                  top: constraints.maxHeight * p.dy,
                  child: Opacity(
                    opacity: 0.5,
                    child: Image.asset(
                      'assets/images/bintang.png',
                      width: 14,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
