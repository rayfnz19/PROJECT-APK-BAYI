import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Wrap each screen with this widget to get the blue -> white gradient
/// background, matching the app's base style.
class DecorativeBackground extends StatelessWidget {
  final Widget child;

  const DecorativeBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // width/height: double.infinity forces this to fill whatever space
      // the parent gives it (always bounded - Scaffold's body - wherever
      // this is used). Without this, Container only sizes itself to fit
      // its child, and every screen wraps this in a scrolling widget
      // (ListView/SingleChildScrollView) that shrink-wraps to CONTENT
      // height. On a screen with short content (e.g. BuyCreditsScreen),
      // the gradient would stop partway down and expose whatever's
      // behind it - scaffoldBackgroundColor is Colors.transparent in
      // AppTheme, so that showed up as a plain black area below the
      // content instead of the gradient continuing to the bottom.
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: child,
    );
  }
}
