import 'package:flutter/material.dart';

import 'app_fonts.dart';

/// Typography for Salat. Every font is bundled as an asset:
/// - the selected display font (default Space Grotesk) for headings, times and
///   numerals;
/// - the selected body font (default Plus Jakarta Sans) for text and labels;
/// - Amiri for Arabic text, always.
///
/// The active families reach widgets through [SalatFonts] (`context.fonts`)
/// and through the [ThemeData] text theme, so changing the font in Settings
/// updates the whole app, including custom-painted surfaces.
abstract final class AppTypography {
  static TextTheme textTheme(
    Color primary,
    Color secondary, {
    AppFontPair fonts = const AppFontPair(),
  }) {
    final body = fonts.bodyFamily;
    final display = fonts.displayFamily;
    // Condensed faces need a little air; serif faces read better tightened.
    final tracking = fonts.display.tracking;
    TextStyle base({
      required double size,
      required FontWeight weight,
      Color? color,
      double? height,
      double? letterSpacing,
      String? family,
    }) => TextStyle(
      fontFamily: family ?? body,
      fontSize: size,
      fontWeight: weight,
      color: color ?? primary,
      height: height ?? 1.25,
      letterSpacing: letterSpacing,
    );

    return TextTheme(
      displayLarge: base(
        size: 44,
        weight: FontWeight.w700,
        family: display,
        height: 1.05,
        letterSpacing: -1.0 + tracking,
      ),
      displayMedium: base(
        size: 36,
        weight: FontWeight.w700,
        family: display,
        height: 1.08,
        letterSpacing: -0.6 + tracking,
      ),
      displaySmall: base(
        size: 30,
        weight: FontWeight.w700,
        family: display,
        height: 1.12,
        letterSpacing: -0.3 + tracking,
      ),
      headlineLarge: base(
        size: 26,
        weight: FontWeight.w700,
        family: display,
        height: 1.18,
        letterSpacing: tracking == 0 ? null : tracking,
      ),
      headlineMedium: base(
        size: 22,
        weight: FontWeight.w700,
        family: display,
        height: 1.2,
        letterSpacing: tracking == 0 ? null : tracking,
      ),
      headlineSmall: base(
        size: 19,
        weight: FontWeight.w600,
        family: display,
        height: 1.25,
        letterSpacing: tracking == 0 ? null : tracking,
      ),
      titleLarge: base(size: 18, weight: FontWeight.w700, height: 1.3),
      titleMedium: base(size: 16, weight: FontWeight.w600, height: 1.3),
      titleSmall: base(size: 14, weight: FontWeight.w600, height: 1.3),
      bodyLarge: base(size: 16, weight: FontWeight.w400, height: 1.5),
      bodyMedium: base(
        size: 14,
        weight: FontWeight.w400,
        height: 1.45,
        color: primary,
      ),
      bodySmall: base(
        size: 12.5,
        weight: FontWeight.w400,
        height: 1.4,
        color: secondary,
      ),
      labelLarge: base(size: 14, weight: FontWeight.w700, height: 1.2),
      labelMedium: base(
        size: 12,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.2,
      ),
      labelSmall: base(
        size: 11,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.6,
        color: secondary,
      ),
    );
  }

  /// Arabic text style (always Amiri, regardless of the selected Latin fonts).
  static TextStyle arabic({
    double size = 22,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.35,
  }) => TextStyle(
    fontFamily: kArabicFontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  /// Tabular numerals for countdowns and clocks.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];
}
