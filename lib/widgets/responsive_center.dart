import 'package:flutter/material.dart';

/// Centers [child] and caps its width so pages don't stretch full-bleed on
/// wide screens like iPad — content stays readable and the layout stays
/// intentional instead of just scaling up.
///
/// Use around the body content of a screen (inside the padding), not around
/// the whole [Scaffold].
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 560,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      // heightFactor: 1 forces this to always shrink-wrap to its child's
      // height. Without it, Align only shrink-wraps when the incoming
      // height constraint is infinite (e.g. inside a ListView) - in a
      // context with a bounded-but-generous height constraint (like
      // Scaffold's bottomNavigationBar slot), it instead expands to fill
      // that whole height. That's what was pushing the bottom
      // NavigationBar (Home/Translator/Profile) out of view: Align was
      // ballooning to nearly full screen height, so Scaffold shrank the
      // body to make room, and the NavigationBar itself ended up
      // positioned top-aligned inside that oversized box - past what's
      // actually visible on screen. This widget only ever needs to cap
      // width, so height should always just match the child.
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
