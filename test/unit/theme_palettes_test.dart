import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/app/theme/app_colors.dart';
import 'package:salat/app/theme/app_fonts.dart';
import 'package:salat/app/theme/app_theme.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const namedThemes = [
    AppThemePreference.tealNight,
    AppThemePreference.light,
    AppThemePreference.midnight,
    AppThemePreference.desert,
    AppThemePreference.purple,
    AppThemePreference.emerald,
    AppThemePreference.ocean,
    AppThemePreference.rose,
    AppThemePreference.frost,
  ];

  group('Reference themes', () {
    test('exactly the nine reference themes are selectable, in reference order', () {
      expect(
        AppThemePreference.values.map((t) => t.name).toList(),
        [
          'system',
          'tealNight',
          'light',
          'midnight',
          'desert',
          'purple',
          'emerald',
          'ocean',
          'rose',
          'frost',
        ],
      );
      expect(SalatPalettes.byName.keys.toList(), [
        for (final theme in namedThemes) theme.name,
      ]);
      expect(SalatPalettes.byName, hasLength(9));
      expect(SalatPalettes.all, hasLength(9));
      for (final theme in namedThemes) {
        final palette = SalatPalettes.byName[theme.name]!;
        expect(palette.isDark, !theme.isLight, reason: theme.name);
        expect(theme.isSystem, isFalse);
        expect(theme.label, isNotEmpty);
        expect(theme.description, isNotEmpty);
      }
      // Labels are distinct and match the reference site's names.
      expect(AppThemePreference.values.map((t) => t.label).toSet(), hasLength(10));
      expect(AppThemePreference.tealNight.label, 'Teal Night');
      expect(AppThemePreference.light.label, 'Light');
      expect(AppThemePreference.midnight.label, 'Midnight Blue');
      expect(AppThemePreference.desert.label, 'Desert Sand');
      expect(AppThemePreference.purple.label, 'Royal Purple');
      expect(AppThemePreference.emerald.label, 'Emerald Dawn');
      expect(AppThemePreference.ocean.label, 'Ocean Blue');
      expect(AppThemePreference.rose.label, 'Rose Gold');
      expect(AppThemePreference.frost.label, 'Frost');
    });

    test('Teal Night (the reference default) keeps the Salat signature palette', () {
      const p = SalatPalette.tealNight;
      expect(p.isDark, isTrue);
      expect(p.background, const Color(0xFF04211F));
      expect(p.backgroundAlt, const Color(0xFF04161C));
      expect(p.gold, const Color(0xFFE9C97F));
      expect(p.goldSoft, const Color(0xFFF3E2B6));
      expect(p.textPrimary, const Color(0xFFF4EDDD));
      expect(p.primary, const Color(0xFFE9C97F));
      expect(p.accent, const Color(0xFF3BB8AC));
    });

    test('Light uses the reference blue accent on warm paper white', () {
      const p = SalatPalette.light;
      expect(p.isDark, isFalse);
      expect(p.background, const Color(0xFFF8F6F0));
      expect(p.backgroundAlt, const Color(0xFFE8E4DA));
      expect(p.textPrimary, const Color(0xFF1A1A1A));
      expect(p.accent, const Color(0xFF2563EB));
      expect(p.primary, const Color(0xFF2563EB));
      expect(p.gold, const Color(0xFFB8860B));
      expect(p.surface, const Color(0xFFFFFFFF));
    });

    test('Midnight Blue, Royal Purple, Emerald Dawn, Ocean Blue and Rose Gold', () {
      const midnight = SalatPalette.midnight;
      expect(midnight.isDark, isTrue);
      expect(midnight.background, const Color(0xFF111640));
      expect(midnight.backgroundAlt, const Color(0xFF0A0E27));
      expect(midnight.textPrimary, const Color(0xFFE2E8F0));
      expect(midnight.accent, const Color(0xFF60A5FA));
      expect(midnight.gold, const Color(0xFFE9C97F));

      const purple = SalatPalette.purple;
      expect(purple.isDark, isTrue);
      expect(purple.background, const Color(0xFF2D1B4E));
      expect(purple.backgroundAlt, const Color(0xFF1A0A2E));
      expect(purple.textPrimary, const Color(0xFFF0E6FF));
      expect(purple.gold, const Color(0xFFE9C97F));
      // The reference accent (#A855F7) is lifted slightly for legible text;
      // violet keeps blue dominant, then red, then green.
      expect(purple.accent.b, greaterThan(purple.accent.r));
      expect(purple.accent.r, greaterThan(purple.accent.g));

      const emerald = SalatPalette.emerald;
      expect(emerald.isDark, isTrue);
      expect(emerald.background, const Color(0xFF06261C));
      expect(emerald.backgroundAlt, const Color(0xFF04140F));
      expect(emerald.textPrimary, const Color(0xFFE8F5EF));
      expect(emerald.accent, const Color(0xFF34D399));

      const ocean = SalatPalette.ocean;
      expect(ocean.isDark, isTrue);
      expect(ocean.background, const Color(0xFF06243A));
      expect(ocean.backgroundAlt, const Color(0xFF031321));
      expect(ocean.textPrimary, const Color(0xFFE0F2FE));
      expect(ocean.accent, const Color(0xFF38BDF8));

      const rose = SalatPalette.rose;
      expect(rose.isDark, isTrue);
      expect(rose.background, const Color(0xFF2A101C));
      expect(rose.backgroundAlt, const Color(0xFF170912));
      expect(rose.textPrimary, const Color(0xFFFDE8EE));
      expect(rose.accent, const Color(0xFFFB7185));
      // Rose Gold swaps the usual gold for a warm peach gold.
      expect(rose.gold, const Color(0xFFF2C49B));
      expect(rose.goldSoft, const Color(0xFFF8D9BD));
    });

    test('Desert Sand and Frost are light themes with the reference backgrounds', () {
      const desert = SalatPalette.desert;
      expect(desert.isDark, isFalse);
      expect(desert.background, const Color(0xFFF5E6C8));
      expect(desert.backgroundAlt, const Color(0xFFE5D0A8));
      expect(desert.textPrimary, const Color(0xFF3D2B1F));
      expect(desert.gold, const Color(0xFF8B6914));
      // Warm amber primary darkened enough for white button text.
      expect(contrast(desert.primary, Colors.white), greaterThanOrEqualTo(4.5));

      const frost = SalatPalette.frost;
      expect(frost.isDark, isFalse);
      expect(frost.background, const Color(0xFFF3F7FB));
      expect(frost.backgroundAlt, const Color(0xFFDCE6F2));
      expect(frost.textPrimary, const Color(0xFF0F172A));
      expect(frost.gold, const Color(0xFFA16207));
      // Frost's primary is a crisp sky blue (blue channel dominant).
      expect(frost.primary.b, greaterThan(frost.primary.r));
      expect(frost.primary.b, greaterThan(0.5));
      expect(contrast(frost.primary, Colors.white), greaterThanOrEqualTo(4.5));
    });

    test('every palette meets contrast targets for text and controls', () {
      for (final entry in SalatPalettes.byName.entries) {
        final p = entry.value;
        final name = entry.key;
        void atLeast(double min, Color a, Color b, String pair) {
          expect(
            contrast(a, b),
            greaterThanOrEqualTo(min),
            reason: '$name: $pair',
          );
        }

        atLeast(7.0, p.textPrimary, p.background, 'primary text on background');
        atLeast(4.5, p.textPrimary, p.surface, 'primary text on surface');
        atLeast(4.5, p.textSecondary, p.surface, 'secondary text on surface');
        atLeast(3.3, p.textMuted, p.surface, 'muted text on surface');
        atLeast(4.5, p.accent, p.surfaceAlt, 'accent on raised surface');
        atLeast(4.5, p.accent, p.background, 'accent text on background');
        atLeast(4.5, p.onPrimary, p.primary, 'button label on primary');
        atLeast(4.5, p.onAccent, p.accent, 'label on accent');
        atLeast(4.5, p.goldInk, p.goldSoft, 'chip ink on goldSoft');
        atLeast(4.5, p.heroText, p.heroStart, 'hero text on hero gradient');
        atLeast(4.5, p.heroMuted, p.heroStart, 'hero muted on hero gradient');
        atLeast(4.5, p.heroAccent, p.heroStart, 'hero accent on hero gradient');
        atLeast(4.5, p.heroText, p.heroEnd, 'hero text on hero end');
        atLeast(3.0, p.gold, p.surface, 'gold icon on surface');
        atLeast(3.0, p.success, p.surface, 'success on surface');
        atLeast(3.0, p.warning, p.surface, 'warning on surface');
        atLeast(3.0, p.danger, p.surface, 'danger on surface');
      }
    });

    test('surfaces are layered from dark to light within each palette', () {
      for (final entry in SalatPalettes.byName.entries) {
        final p = entry.value;
        final bgLum = p.background.computeLuminance();
        final surfaceLum = p.surface.computeLuminance();
        final surfaceAltLum = p.surfaceAlt.computeLuminance();
        if (p.isDark) {
          expect(surfaceLum, greaterThan(bgLum), reason: '${entry.key} surface');
          expect(
            surfaceAltLum,
            greaterThan(surfaceLum),
            reason: '${entry.key} surfaceAlt',
          );
        } else {
          expect(surfaceLum, greaterThan(bgLum), reason: '${entry.key} surface');
          expect(
            surfaceAltLum,
            lessThanOrEqualTo(surfaceLum),
            reason: '${entry.key} surfaceAlt',
          );
        }
        // Hero cards are always dark panels with light text.
        expect(p.heroStart.computeLuminance(), lessThan(0.2), reason: entry.key);
        expect(p.heroText.computeLuminance(), greaterThan(0.6), reason: entry.key);
      }
    });
  });

  group('Preference resolution', () {
    test('System resolves to Teal Night in dark mode and Light in light mode', () {
      expect(
        AppThemePreference.system.resolve(systemIsDark: true),
        AppThemePreference.tealNight,
      );
      expect(
        AppThemePreference.system.resolve(systemIsDark: false),
        AppThemePreference.light,
      );
      expect(AppThemePreference.system.isSystem, isTrue);
    });

    test('named themes resolve to themselves regardless of device mode', () {
      for (final theme in namedThemes) {
        expect(theme.isSystem, isFalse);
        expect(theme.resolve(systemIsDark: true), theme);
        expect(theme.resolve(systemIsDark: false), theme);
      }
    });

    test('SalatPalettes.resolve falls back safely for unknown ids', () {
      expect(
        SalatPalettes.resolve('midnight', fallbackDark: false),
        same(SalatPalette.midnight),
      );
      expect(
        SalatPalettes.resolve('unknown', fallbackDark: true),
        same(SalatPalette.tealNight),
      );
      expect(
        SalatPalettes.resolve('unknown', fallbackDark: false),
        same(SalatPalette.light),
      );
    });
  });

  group('AppTheme integration', () {
    test('every palette produces a matching ThemeData', () {
      for (final entry in SalatPalettes.byName.entries) {
        final p = entry.value;
        final theme = AppTheme.forPalette(p);
        final name = entry.key;
        expect(
          theme.brightness,
          p.isDark ? Brightness.dark : Brightness.light,
          reason: name,
        );
        expect(theme.scaffoldBackgroundColor, p.background, reason: name);
        expect(theme.colorScheme.primary, p.primary, reason: name);
        expect(theme.colorScheme.secondary, p.accent, reason: name);
        expect(theme.colorScheme.surface, p.surface, reason: name);
        expect(theme.colorScheme.onSurface, p.textPrimary, reason: name);
        expect(theme.extension<SalatPalette>(), same(p), reason: name);
        // Snack bars use theme-aware surfaces rather than fixed teal/gold.
        expect(
          theme.snackBarTheme.backgroundColor,
          p.isDark ? p.surfaceAlt : p.heroStart,
          reason: name,
        );
        expect(
          theme.snackBarTheme.contentTextStyle?.color,
          p.isDark ? p.textPrimary : p.heroText,
          reason: name,
        );
        // Default typography unless a font pair is passed.
        expect(theme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
        expect(theme.textTheme.headlineMedium?.fontFamily, 'SpaceGrotesk');
      }
    });

    test('font choice and theme palette combine independently', () {
      const fonts = AppFontPair(displayId: 'playfairDisplay', bodyId: 'lato');
      final theme = AppTheme.forPalette(SalatPalette.desert, fonts: fonts);
      expect(theme.brightness, Brightness.light);
      expect(theme.textTheme.headlineMedium?.fontFamily, 'PlayfairDisplay');
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Lato');
      expect(theme.extension<SalatPalette>(), same(SalatPalette.desert));
      expect(theme.extension<SalatFonts>()?.displayFamily, 'PlayfairDisplay');
      expect(theme.extension<SalatFonts>()?.bodyFamily, 'Lato');
    });
  });

  group('AppSettings theme persistence', () {
    test('defaults to System', () {
      expect(const AppSettings().themePreference, AppThemePreference.system);
      expect(const AppSettings().toJson()['themePreference'], 'system');
    });

    test('every theme round-trips through JSON', () {
      for (final theme in AppThemePreference.values) {
        final settings = AppSettings(themePreference: theme);
        final restored = AppSettings.fromJson(settings.toJson());
        expect(restored.themePreference, theme, reason: theme.name);
        expect(restored.toJson()['themePreference'], theme.name);
      }
    });

    test('legacy "dark" is migrated to Teal Night', () {
      final restored = AppSettings.fromJson({'themePreference': 'dark'});
      expect(restored.themePreference, AppThemePreference.tealNight);
    });

    test('unknown or malformed theme values fall back to System', () {
      expect(
        AppSettings.fromJson({'themePreference': 'neon'}).themePreference,
        AppThemePreference.system,
      );
      expect(
        AppSettings.fromJson({'themePreference': 42}).themePreference,
        AppThemePreference.system,
      );
      expect(
        AppSettings.fromJson({'themePreference': null}).themePreference,
        AppThemePreference.system,
      );
    });

    test('copyWith switches themes while keeping the font choice', () {
      const base = AppSettings(
        displayFontId: 'playfairDisplay',
        bodyFontId: 'lato',
      );
      final switched = base.copyWith(themePreference: AppThemePreference.rose);
      expect(switched.themePreference, AppThemePreference.rose);
      expect(switched.displayFontId, 'playfairDisplay');
      expect(switched.bodyFontId, 'lato');
      expect(base.copyWith().themePreference, AppThemePreference.system);
    });
  });
}
