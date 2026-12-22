import 'package:flutter/material.dart';

import '../../core/typography/app_fonts.dart';

/// The active font families, provided to the widget tree as a
/// [ThemeExtension] so any widget can read them via `context.fonts` and
/// rebuild automatically when the user picks another font.
@immutable
class SalatFonts extends ThemeExtension<SalatFonts> {
  const SalatFonts({
    required this.displayFamily,
    required this.bodyFamily,
    this.arabicFamily = kArabicFontFamily,
  });

  factory SalatFonts.fromPair(AppFontPair pair) => SalatFonts(
    displayFamily: pair.displayFamily,
    bodyFamily: pair.bodyFamily,
  );

  static const SalatFonts fallback = SalatFonts(
    displayFamily: 'SpaceGrotesk',
    bodyFamily: 'PlusJakartaSans',
  );

  final String displayFamily;
  final String bodyFamily;
  final String arabicFamily;

  static SalatFonts of(BuildContext context) =>
      Theme.of(context).extension<SalatFonts>() ?? fallback;

  @override
  SalatFonts copyWith({
    String? displayFamily,
    String? bodyFamily,
    String? arabicFamily,
  }) => SalatFonts(
    displayFamily: displayFamily ?? this.displayFamily,
    bodyFamily: bodyFamily ?? this.bodyFamily,
    arabicFamily: arabicFamily ?? this.arabicFamily,
  );

  @override
  SalatFonts lerp(ThemeExtension<SalatFonts>? other, double t) {
    if (other is! SalatFonts) return this;
    return t < 0.5 ? this : other;
  }
}

extension SalatFontsContext on BuildContext {
  /// Active body/display/arabic font families for the current theme.
  SalatFonts get fonts => SalatFonts.of(this);
}
