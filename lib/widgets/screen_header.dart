import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:keepgo/utils/app_theme.dart';

class ScreenHeader extends StatelessWidget {
  final String title;

  const ScreenHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    // inside the menu there is nothing to go back to, so no arrow
    final canGoBack = Navigator.of(context).canPop();

    return SizedBox(
      height: 48,
      child: Row(
        children: [
          if (canGoBack)
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
            )
          else
            const SizedBox(width: 12),
          Text(
            title,
            style: GoogleFonts.fredoka(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
