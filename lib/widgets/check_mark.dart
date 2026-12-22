import 'package:flutter/material.dart';
import 'package:keepgo/utils/app_theme.dart';

class CheckMark extends StatelessWidget {
  final bool done;
  final VoidCallback onTap;

  const CheckMark({super.key, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: done ? AppColors.primary : Colors.transparent,
          border: Border.all(color: AppColors.primary, width: 2),
          borderRadius: BorderRadius.circular(9),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: done
              ? const Icon(
                  Icons.check,
                  key: ValueKey('on'),
                  size: 18,
                  color: Colors.white,
                )
              : const SizedBox.shrink(key: ValueKey('off')),
        ),
      ),
    );
  }
}
