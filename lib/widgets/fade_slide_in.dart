import 'package:flutter/material.dart';

// Wrap a list item in this: it fades in, rises, and grows a little.
// Items further down the list start a little later.
class FadeSlideIn extends StatelessWidget {
  final int index;
  final Widget child;

  const FadeSlideIn({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final delay = (index > 7 ? 7 : index) * 70; // milliseconds
    final total = 450 + delay;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1.0, curve: Curves.easeOutCubic),
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - value)),
            child: Transform.scale(scale: 0.95 + 0.05 * value, child: child),
          ),
        );
      },
      child: child,
    );
  }
}