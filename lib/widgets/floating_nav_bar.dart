import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:keepgo/utils/app_theme.dart';

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

class FloatingNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;

  const FloatingNavBar({
    super.key,
    required this.index,
    required this.onSelect,
  });

  static const _items = [
    _NavItem(Icons.task_alt_outlined, 'Tasks'),
    _NavItem(Icons.event_available_outlined, 'Habits'),
    _NavItem(Icons.insert_chart_outlined, 'Stats'),
    _NavItem(Icons.category_outlined, 'Categories'),
    _NavItem(Icons.cloud_upload_outlined, 'Backup'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(8),
        // the same recipe as the floating + button
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.ink, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000), // a soft shadow, like elevation 2
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [for (var i = 0; i < _items.length; i++) _buildItem(i)],
        ),
      ),
    );
  }

  Widget _buildItem(int i) {
    final selected = i == index;
    final item = _items[i];

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 9),
          decoration: BoxDecoration(
            // selected: dark blue pill. Not selected: nothing, the amber shows.
            color: selected ? AppColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                size: 24,
                color: selected ? AppColors.accent : AppColors.ink,
              ),
              // the name grows out of the icon when selected
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          item.label,
                          style: GoogleFonts.fredoka(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
