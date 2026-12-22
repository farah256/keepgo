import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// "Icy Blue & Charcoal Gray", on a light page.
// Every color in the app comes from this one place.
class AppColors {
  static const Color primary = Color(0xFF383C44); // charcoal: buttons, active things
  static const Color ink = Color(0xFF2B2E35); // text
  static const Color muted = Color(0xFF667180); // quiet text (slate)

  static const Color accent = Color(0xFFB4D2E8); // icy blue: floating button, menu
  static const Color steel = Color(0xFF8FB2CB); // deeper icy blue
  static const Color tint = Color(0xFFDDEAF4); // pale icy blue: tab bar, small pills

  static const Color background = Color(0xFFF2F7FB); // the page: almost white, icy
  static const Color card = Colors.white;
  static const Color soft = Color(0xFFE8F0F6); // empty boxes
  static const Color line = Color(0xFFD3E0EA); // thin borders
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      secondary: AppColors.accent,
    ),
  );

  return base.copyWith(
    // Nunito: rounded, friendly, and very clear for reading tasks
    textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    iconTheme: const IconThemeData(color: AppColors.ink),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.primary,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      hintStyle: TextStyle(color: AppColors.muted),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.tint,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primary,
      contentTextStyle: GoogleFonts.nunito(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
  );
}