import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:keepgo/utils/app_theme.dart';

class AppTabBar extends StatelessWidget {
  final TabController controller;
  final List<String> labels;

  const AppTabBar({super.key, required this.controller, required this.labels});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        splashBorderRadius: BorderRadius.circular(20),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.ink,
        labelStyle: GoogleFonts.fredoka(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.fredoka(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        tabs: [for (final label in labels) Tab(height: 38, text: label)],
      ),
    );
  }
}
