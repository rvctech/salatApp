import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        secondary: AppColors.tealGlow,
        surface: AppColors.deep,
        onPrimary: AppColors.night,
        onSecondary: AppColors.cream,
        onSurface: AppColors.cream,
      ),
      scaffoldBackgroundColor: AppColors.deep,
      textTheme: TextTheme(
        displayLarge: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        displayMedium: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        displaySmall: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        headlineLarge: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        headlineSmall: GoogleFonts.plusJakartaSans(
          color: AppColors.cream,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontWeight: FontWeight.bold,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          color: AppColors.cream,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: GoogleFonts.plusJakartaSans(
          color: AppColors.cream,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: GoogleFonts.plusJakartaSans(color: AppColors.cream),
        bodyMedium: GoogleFonts.plusJakartaSans(color: AppColors.cream),
        bodySmall: GoogleFonts.plusJakartaSans(color: AppColors.cream),
        labelLarge: GoogleFonts.plusJakartaSans(
          color: AppColors.cream,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: GoogleFonts.plusJakartaSans(color: AppColors.cream),
        labelSmall: GoogleFonts.plusJakartaSans(color: AppColors.cream),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.night,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: AppColors.cream),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          color: AppColors.cream,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: const IconThemeData(color: AppColors.cream),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.white8),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.night,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.night,
      ),
    );
  }
}
