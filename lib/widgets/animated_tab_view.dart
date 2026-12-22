import 'package:flutter/material.dart';

// A TabBarView where each page turns, shrinks and fades as it leaves or arrives.
class AnimatedTabView extends StatelessWidget {
  final TabController controller;
  final List<Widget> children;

  const AnimatedTabView({
    super.key,
    required this.controller,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      controller: controller,
      children: [
        for (var i = 0; i < children.length; i++)
          AnimatedBuilder(
            animation: controller.animation!,
            child: children[i],
            builder: (context, child) {
              // 0 = this page is in the center; -1 / +1 = one page away
              final offset =
                  (controller.animation!.value - i).clamp(-1.0, 1.0).toDouble();
              final distance = offset.abs();

              return Opacity(
                opacity: 1 - 0.7 * distance,
                child: Transform(
                  // the page turns around its edge nearest the center
                  alignment: offset > 0
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012) // a little perspective
                    ..rotateY(offset * 0.45)
                    // ignore: deprecated_member_use
                    ..scale(1 - 0.12 * distance),
                  child: child,
                ),
              );
            },
          ),
      ],
    );
  }
}