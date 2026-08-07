import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Sesuai screenshot: rating pakai 6 bintang, bisa di-tap.
class StarRating extends StatelessWidget {
  final int rating;
  final int maxStars;
  final ValueChanged<int> onChanged;
  final double size;

  const StarRating({
    super.key,
    required this.rating,
    required this.onChanged,
    this.maxStars = 6,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(maxStars, (index) {
        final filled = index < rating;
        return GestureDetector(
          onTap: () => onChanged(index + 1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Opacity(
              opacity: filled ? 1 : 0.25,
              child: Image.asset(
                'assets/images/bintang.png',
                width: size,
                height: size,
                errorBuilder: (_, __, ___) => Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  color: AppColors.star,
                  size: size,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
