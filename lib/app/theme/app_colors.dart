import 'package:flutter/material.dart';

/// Reference palette sampled from the Salat Times reference site:
/// deep teal/navy backgrounds, warm gold accents, cream text and glass cards.
abstract final class AppColors {
  static const deepTeal = Color(0xFF04211F);
  static const deepTealCard = Color(0xFF062B28);
  static const deepNavy = Color(0xFF04161C);
  static const gold = Color(0xFFE9C97F);
  static const goldSoft = Color(0xFFF3E2B6);
  static const cream = Color(0xFFF4EDDD);
  static const tealAccent = Color(0xFF1D8A82);

  static const lightBackground = Color(0xFFF6F1E6);
  static const lightSurface = Color(0xFFFFFDF8);
}

/// Semantic colors that go beyond Material's [ColorScheme], available through
/// `Theme.of(context).extension<SalatPalette>()`.
@immutable
class SalatPalette extends ThemeExtension<SalatPalette> {
  const SalatPalette({
    required this.background,
    required this.backgroundAlt,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.gold,
    required this.goldSoft,
    required this.goldInk,
    required this.success,
    required this.warning,
    required this.danger,
    required this.heroStart,
    required this.heroEnd,
    required this.heroText,
    required this.heroMuted,
    required this.heroAccent,
    required this.nextSurface,
    required this.nextBorder,
    required this.navBar,
    required this.navIndicator,
    required this.inputFill,
    required this.scrim,
    required this.isDark,
  });

  final Color background;
  final Color backgroundAlt;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color gold;
  final Color goldSoft;

  /// Dark text used on top of [goldSoft] chips in both themes.
  final Color goldInk;
  final Color success;
  final Color warning;
  final Color danger;
  final Color heroStart;
  final Color heroEnd;
  final Color heroText;
  final Color heroMuted;
  final Color heroAccent;
  final Color nextSurface;
  final Color nextBorder;
  final Color navBar;
  final Color navIndicator;
  final Color inputFill;
  final Color scrim;
  final bool isDark;

  // tealNight
  static const tealNight = SalatPalette(
    background: Color(0xFF04211F),
    backgroundAlt: Color(0xFF04161C),
    surface: Color(0xFF08302D),
    surfaceAlt: Color(0xFF0B3935),
    border: Color(0xFF114742),
    divider: Color(0xFF0E3F3B),
    textPrimary: Color(0xFFF4EDDD),
    textSecondary: Color(0xFFAEB7AB),
    textMuted: Color(0xFF809389),
    primary: Color(0xFFE9C97F),
    onPrimary: Color(0xFF211C12),
    accent: Color(0xFF3BB8AC),
    onAccent: Color(0xFF031015),
    gold: Color(0xFFE9C97F),
    goldSoft: Color(0xFFF3E2B6),
    goldInk: Color(0xFF252014),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF124A45),
    heroEnd: Color(0xFF062B28),
    heroText: Color(0xFFF8F3E9),
    heroMuted: Color(0xFFB0BCAF),
    heroAccent: Color(0xFFEED498),
    nextSurface: Color(0xFF0E413C),
    nextBorder: Color(0xFFB7A269),
    navBar: Color(0xFF052523),
    navIndicator: Color(0x33E9C97F),
    inputFill: Color(0xFF0B3935),
    scrim: Color(0xCC04161C),
    isDark: true,
  );
  // midnight
  static const midnight = SalatPalette(
    background: Color(0xFF111640),
    backgroundAlt: Color(0xFF0A0E27),
    surface: Color(0xFF1C2454),
    surfaceAlt: Color(0xFF212C5F),
    border: Color(0xFF283A70),
    divider: Color(0xFF243267),
    textPrimary: Color(0xFFE2E8F0),
    textSecondary: Color(0xFFA8B0C4),
    textMuted: Color(0xFF828AA8),
    primary: Color(0xFFE9C97F),
    onPrimary: Color(0xFF211C12),
    accent: Color(0xFF60A5FA),
    onAccent: Color(0xFF080A1D),
    gold: Color(0xFFE9C97F),
    goldSoft: Color(0xFFF3E2B6),
    goldInk: Color(0xFF252014),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF293C74),
    heroEnd: Color(0xFF1A1F4E),
    heroText: Color(0xFFECF0F5),
    heroMuted: Color(0xFFAAB4CB),
    heroAccent: Color(0xFFEED498),
    nextSurface: Color(0xFF243369),
    nextBorder: Color(0xFFB8A06C),
    navBar: Color(0xFF151A46),
    navIndicator: Color(0x33E9C97F),
    inputFill: Color(0xFF212C5F),
    scrim: Color(0xCC0A0E27),
    isDark: true,
  );
  // purple
  static const purple = SalatPalette(
    background: Color(0xFF2D1B4E),
    backgroundAlt: Color(0xFF1A0A2E),
    surface: Color(0xFF41286D),
    surfaceAlt: Color(0xFF482B76),
    border: Color(0xFF522F85),
    divider: Color(0xFF4D2D7D),
    textPrimary: Color(0xFFF0E6FF),
    textSecondary: Color(0xFFBEAED6),
    textMuted: Color(0xFF9C88BA),
    primary: Color(0xFFE9C97F),
    onPrimary: Color(0xFF211C12),
    accent: Color(0xFFC791F7),
    onAccent: Color(0xFF140822),
    gold: Color(0xFFE9C97F),
    goldSoft: Color(0xFFF3E2B6),
    goldInk: Color(0xFF252014),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF5B3E87),
    heroEnd: Color(0xFF3D2668),
    heroText: Color(0xFFF5EFFF),
    heroMuted: Color(0xFFC7B8DD),
    heroAccent: Color(0xFFEED498),
    nextSurface: Color(0xFF52377E),
    nextBorder: Color(0xFFBB9F6D),
    navBar: Color(0xFF331F58),
    navIndicator: Color(0x33E9C97F),
    inputFill: Color(0xFF482B76),
    scrim: Color(0xCC1A0A2E),
    isDark: true,
  );
  // emerald
  static const emerald = SalatPalette(
    background: Color(0xFF06261C),
    backgroundAlt: Color(0xFF04140F),
    surface: Color(0xFF0B3F2F),
    surfaceAlt: Color(0xFF0E4936),
    border: Color(0xFF125941),
    divider: Color(0xFF10503B),
    textPrimary: Color(0xFFE8F5EF),
    textSecondary: Color(0xFFA7C1B7),
    textMuted: Color(0xFF7B9F92),
    primary: Color(0xFFE9C97F),
    onPrimary: Color(0xFF211C12),
    accent: Color(0xFF34D399),
    onAccent: Color(0xFF030F0B),
    gold: Color(0xFFE9C97F),
    goldSoft: Color(0xFFF3E2B6),
    goldInk: Color(0xFF252014),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF135C43),
    heroEnd: Color(0xFF0A3A2B),
    heroText: Color(0xFFF0F8F5),
    heroMuted: Color(0xFFADCABF),
    heroAccent: Color(0xFFEED498),
    nextSurface: Color(0xFF10523C),
    nextBorder: Color(0xFFB7A166),
    navBar: Color(0xFF082E22),
    navIndicator: Color(0x33E9C97F),
    inputFill: Color(0xFF0E4936),
    scrim: Color(0xCC04140F),
    isDark: true,
  );
  // ocean
  static const ocean = SalatPalette(
    background: Color(0xFF06243A),
    backgroundAlt: Color(0xFF031321),
    surface: Color(0xFF0C3A58),
    surfaceAlt: Color(0xFF0F4363),
    border: Color(0xFF135073),
    divider: Color(0xFF11496A),
    textPrimary: Color(0xFFE0F2FE),
    textSecondary: Color(0xFFA1BDCF),
    textMuted: Color(0xFF789AB0),
    primary: Color(0xFFE9C97F),
    onPrimary: Color(0xFF211C12),
    accent: Color(0xFF38BDF8),
    onAccent: Color(0xFF020E19),
    gold: Color(0xFFE9C97F),
    goldSoft: Color(0xFFF3E2B6),
    goldInk: Color(0xFF252014),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF145377),
    heroEnd: Color(0xFF0A3552),
    heroText: Color(0xFFEBF7FE),
    heroMuted: Color(0xFFA9C6D8),
    heroAccent: Color(0xFFEED498),
    nextSurface: Color(0xFF114A6C),
    nextBorder: Color(0xFFB6A16A),
    navBar: Color(0xFF082B44),
    navIndicator: Color(0x33E9C97F),
    inputFill: Color(0xFF0F4363),
    scrim: Color(0xCC031321),
    isDark: true,
  );
  // rose
  static const rose = SalatPalette(
    background: Color(0xFF2A101C),
    backgroundAlt: Color(0xFF170912),
    surface: Color(0xFF441B2B),
    surfaceAlt: Color(0xFF502131),
    border: Color(0xFF632A3B),
    divider: Color(0xFF592535),
    textPrimary: Color(0xFFFDE8EE),
    textSecondary: Color(0xFFC9ACB5),
    textMuted: Color(0xFFA68490),
    primary: Color(0xFFF2C49B),
    onPrimary: Color(0xFF221B16),
    accent: Color(0xFFFB7185),
    onAccent: Color(0xFF11070E),
    gold: Color(0xFFF2C49B),
    goldSoft: Color(0xFFF8D9BD),
    goldInk: Color(0xFF271F19),
    success: Color(0xFF6FD3A3),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF28B82),
    heroStart: Color(0xFF672C3C),
    heroEnd: Color(0xFF3D1828),
    heroText: Color(0xFFFEF0F4),
    heroMuted: Color(0xFFD0B0B9),
    heroAccent: Color(0xFFF5CDAA),
    nextSurface: Color(0xFF5A2636),
    nextBorder: Color(0xFFC29B7D),
    navBar: Color(0xFF321321),
    navIndicator: Color(0x33F2C49B),
    inputFill: Color(0xFF502131),
    scrim: Color(0xCC170912),
    isDark: true,
  );
  // light
  static const light = SalatPalette(
    background: Color(0xFFF8F6F0),
    backgroundAlt: Color(0xFFE8E4DA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF2F0EB),
    border: Color(0xFFD6D0C0),
    divider: Color(0xFFE2DED0),
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF4F4F4D),
    textMuted: Color(0xFF7C7B78),
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF2563EB),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFFB8860B),
    goldSoft: Color(0xFFF2E9D3),
    goldInk: Color(0xFF533C05),
    success: Color(0xFF1E7A55),
    warning: Color(0xFFA86200),
    danger: Color(0xFFB3261E),
    heroStart: Color(0xFF212121),
    heroEnd: Color(0xFF171717),
    heroText: Color(0xFFFBF8F0),
    heroMuted: Color(0xFFBEBCB6),
    heroAccent: Color(0xFFE3C168),
    nextSurface: Color(0xFFF5EEDD),
    nextBorder: Color(0xFFD3B468),
    navBar: Color(0xFFFFFFFF),
    navIndicator: Color(0xFFD8E3FB),
    inputFill: Color(0xFFF2F0EB),
    scrim: Color(0x99161616),
    isDark: false,
  );
  // desert
  static const desert = SalatPalette(
    background: Color(0xFFF5E6C8),
    backgroundAlt: Color(0xFFE5D0A8),
    surface: Color(0xFFFBF5E8),
    surfaceAlt: Color(0xFFEFE1C5),
    border: Color(0xFFD8CBAF),
    divider: Color(0xFFE4D9C0),
    textPrimary: Color(0xFF3D2B1F),
    textSecondary: Color(0xFF695848),
    textMuted: Color(0xFF8E7D69),
    primary: Color(0xFF8F5605),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF8F5605),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFF8B6914),
    goldSoft: Color(0xFFE7DCC2),
    goldInk: Color(0xFF3F2F09),
    success: Color(0xFF1E7A55),
    warning: Color(0xFFA86200),
    danger: Color(0xFFB3261E),
    heroStart: Color(0xFF4B3428),
    heroEnd: Color(0xFF37271C),
    heroText: Color(0xFFF8F6F1),
    heroMuted: Color(0xFFC8C0B9),
    heroAccent: Color(0xFFC1A769),
    nextSurface: Color(0xFFEBE1CA),
    nextBorder: Color(0xFFB69E65),
    navBar: Color(0xFFFBF5E8),
    navIndicator: Color(0xFFE8D8BF),
    inputFill: Color(0xFFEFE1C5),
    scrim: Color(0x9934251A),
    isDark: false,
  );
  // frost
  static const frost = SalatPalette(
    background: Color(0xFFF3F7FB),
    backgroundAlt: Color(0xFFDCE6F2),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFECF1F8),
    border: Color(0xFFC9D4E2),
    divider: Color(0xFFDCE4EF),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF464D5C),
    textMuted: Color(0xFF737A86),
    primary: Color(0xFF0369A1),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF0369A1),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFFA16207),
    goldSoft: Color(0xFFEEE3D2),
    goldInk: Color(0xFF482C03),
    success: Color(0xFF1E7A55),
    warning: Color(0xFFA86200),
    danger: Color(0xFFB3261E),
    heroStart: Color(0xFF273447),
    heroEnd: Color(0xFF1B2535),
    heroText: Color(0xFFF9F6F0),
    heroMuted: Color(0xFFBEC0C1),
    heroAccent: Color(0xFFDDB35C),
    nextSurface: Color(0xFFF2E9DC),
    nextBorder: Color(0xFFC59E65),
    navBar: Color(0xFFFFFFFF),
    navIndicator: Color(0xFFD2E4EE),
    inputFill: Color(0xFFECF1F8),
    scrim: Color(0x991A2332),
    isDark: false,
  );

  @override
  SalatPalette copyWith({
    Color? background,
    Color? backgroundAlt,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? gold,
    Color? goldSoft,
    Color? goldInk,
    Color? success,
    Color? warning,
    Color? danger,
    Color? heroStart,
    Color? heroEnd,
    Color? heroText,
    Color? heroMuted,
    Color? heroAccent,
    Color? nextSurface,
    Color? nextBorder,
    Color? navBar,
    Color? navIndicator,
    Color? inputFill,
    Color? scrim,
    bool? isDark,
  }) {
    return SalatPalette(
      background: background ?? this.background,
      backgroundAlt: backgroundAlt ?? this.backgroundAlt,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      goldInk: goldInk ?? this.goldInk,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      heroText: heroText ?? this.heroText,
      heroMuted: heroMuted ?? this.heroMuted,
      heroAccent: heroAccent ?? this.heroAccent,
      nextSurface: nextSurface ?? this.nextSurface,
      nextBorder: nextBorder ?? this.nextBorder,
      navBar: navBar ?? this.navBar,
      navIndicator: navIndicator ?? this.navIndicator,
      inputFill: inputFill ?? this.inputFill,
      scrim: scrim ?? this.scrim,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  SalatPalette lerp(ThemeExtension<SalatPalette>? other, double t) {
    if (other is! SalatPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return SalatPalette(
      background: mix(background, other.background),
      backgroundAlt: mix(backgroundAlt, other.backgroundAlt),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      border: mix(border, other.border),
      divider: mix(divider, other.divider),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      gold: mix(gold, other.gold),
      goldSoft: mix(goldSoft, other.goldSoft),
      goldInk: mix(goldInk, other.goldInk),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      danger: mix(danger, other.danger),
      heroStart: mix(heroStart, other.heroStart),
      heroEnd: mix(heroEnd, other.heroEnd),
      heroText: mix(heroText, other.heroText),
      heroMuted: mix(heroMuted, other.heroMuted),
      heroAccent: mix(heroAccent, other.heroAccent),
      nextSurface: mix(nextSurface, other.nextSurface),
      nextBorder: mix(nextBorder, other.nextBorder),
      navBar: mix(navBar, other.navBar),
      navIndicator: mix(navIndicator, other.navIndicator),
      inputFill: mix(inputFill, other.inputFill),
      scrim: mix(scrim, other.scrim),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// The nine colour themes, keyed by the persisted theme id (which matches
/// [AppThemePreference.name] for the non-system choices).
abstract final class SalatPalettes {
  static const Map<String, SalatPalette> byName = {
    'tealNight': SalatPalette.tealNight,
    'light': SalatPalette.light,
    'midnight': SalatPalette.midnight,
    'desert': SalatPalette.desert,
    'purple': SalatPalette.purple,
    'emerald': SalatPalette.emerald,
    'ocean': SalatPalette.ocean,
    'rose': SalatPalette.rose,
    'frost': SalatPalette.frost,
  };

  /// Resolves a stored theme id, falling back to Teal Night (dark) or Light
  /// (system light mode) when the id is unknown.
  static SalatPalette resolve(String name, {required bool fallbackDark}) =>
      byName[name] ??
      (fallbackDark ? SalatPalette.tealNight : SalatPalette.light);

  static List<SalatPalette> get all => byName.values.toList(growable: false);
}

extension SalatPaletteX on BuildContext {
  SalatPalette get palette =>
      Theme.of(this).extension<SalatPalette>() ?? SalatPalette.tealNight;
}
