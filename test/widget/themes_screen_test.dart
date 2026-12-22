import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/app/theme/app_colors.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

void main() {
  final namedThemes = [
    for (final theme in AppThemePreference.values)
      if (!theme.isSystem) theme,
  ];

  Finder key(String value) => find.byKey(ValueKey(value));

  group('Themes screen', () {
    testWidgets('shows the live preview, System and all nine colour swatches', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/themes');
      await app.pump(tester);

      expect(find.text('Themes'), findsWidgets);
      expect(find.text('Nine colour themes · applied instantly across the app'), findsOneWidget);
      expect(key('themes-screen-scroll'), findsOneWidget);

      // The live preview uses the current theme (System → Light in the light
      // test environment).
      expect(key('themes-preview-card'), findsOneWidget);
      expect(tester.widget<Text>(key('themes-preview-name')).data, 'Light');
      expect(tester.widget<Text>(key('themes-preview-brightness')).data, 'Light theme');
      final preview = tester.widget<Container>(key('themes-preview-card'));
      final previewGradient = (preview.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(previewGradient.colors, [SalatPalette.light.heroStart, SalatPalette.light.heroEnd]);

      // System is selected by default and explains the automatic mapping.
      await scrollTo(tester, key('theme-option-system'));
      expect(key('theme-option-system'), findsOneWidget);
      expect(find.text('System'), findsWidgets);
      expect(
        find.text('Follows your device — Teal Night in dark mode, Light in light mode.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('theme-option-system'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );

      // Every reference theme card is listed with its swatch rendered in its
      // own colours.
      for (final option in namedThemes) {
        final card = key('theme-option-${option.name}');
        await scrollTo(tester, card);
        expect(card, findsOneWidget, reason: option.name);
        final palette = SalatPalettes.byName[option.name]!;
        expect(
          find.descendant(of: card, matching: find.text(option.label)),
          findsOneWidget,
          reason: option.name,
        );
        expect(
          find.descendant(of: card, matching: find.text(option.description)),
          findsOneWidget,
          reason: option.name,
        );
        final swatchTitle = tester.widget<Text>(key('theme-swatch-title-${option.name}'));
        expect(swatchTitle.style!.color, palette.textPrimary, reason: option.name);
        expect(
          find.descendant(of: card, matching: find.byIcon(Icons.check_circle_rounded)),
          findsNothing,
          reason: option.name,
        );
      }

      // Explainer at the bottom.
      await scrollTo(tester, find.textContaining('Themes recolour the whole app'));
      expect(find.textContaining('Your font choice, calculation settings'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('dark themes apply their palette, brightness and persist', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/themes');
      final harness = await app.pump(tester);

      final darkThemes = [
        for (final option in namedThemes)
          if (!option.isLight) option,
      ];
      expect(darkThemes.map((t) => t.name), [
        'tealNight',
        'midnight',
        'purple',
        'emerald',
        'ocean',
        'rose',
      ]);

      for (final option in darkThemes) {
        final expected = SalatPalettes.byName[option.name]!;
        final card = key('theme-option-${option.name}');
        await scrollTo(tester, card);
        await tester.tap(card);
        await settle(tester);

        // Persisted and marked selected.
        expect(storedJson(harness)['themePreference'], option.name);
        expect(SettingsRepository(harness.preferences).load().themePreference, option);
        expect(
          find.descendant(of: card, matching: find.byIcon(Icons.check_circle_rounded)),
          findsOneWidget,
          reason: option.name,
        );

        // The whole subtree is re-themed with this palette.
        final ctx = tester.element(key('themes-screen-scroll'));
        expect(ctx.palette.background, expected.background, reason: option.name);
        expect(ctx.palette.backgroundAlt, expected.backgroundAlt, reason: option.name);
        expect(ctx.palette.accent, expected.accent, reason: option.name);
        expect(ctx.palette.primary, expected.primary, reason: option.name);
        expect(ctx.palette.isDark, isTrue, reason: option.name);
        expect(Theme.of(ctx).brightness, Brightness.dark, reason: option.name);
        expect(Theme.of(ctx).colorScheme.primary, expected.primary, reason: option.name);
        expect(Theme.of(ctx).colorScheme.secondary, expected.accent, reason: option.name);
        expect(Theme.of(ctx).scaffoldBackgroundColor, expected.background, reason: option.name);

        // Preview card mirrors the theme in its hero gradient and labels.
        await scrollToTop(tester);
        expect(tester.widget<Text>(key('themes-preview-name')).data, option.label);
        expect(tester.widget<Text>(key('themes-preview-brightness')).data, 'Dark theme');
        final preview = tester.widget<Container>(key('themes-preview-card'));
        final gradient = (preview.decoration! as BoxDecoration).gradient! as LinearGradient;
        expect(gradient.colors, [expected.heroStart, expected.heroEnd], reason: option.name);
      }
      await disposeApp(tester);
    });

    testWidgets('light themes apply their palette and brightness', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/themes');
      final harness = await app.pump(tester);

      final lightThemes = [
        for (final option in namedThemes)
          if (option.isLight) option,
      ];
      expect(lightThemes.map((t) => t.name), ['light', 'desert', 'frost']);

      for (final option in lightThemes) {
        final expected = SalatPalettes.byName[option.name]!;
        final card = key('theme-option-${option.name}');
        await scrollTo(tester, card);
        await tester.tap(card);
        await settle(tester);

        expect(storedJson(harness)['themePreference'], option.name);
        final ctx = tester.element(key('themes-screen-scroll'));
        expect(ctx.palette.background, expected.background, reason: option.name);
        expect(ctx.palette.backgroundAlt, expected.backgroundAlt, reason: option.name);
        expect(ctx.palette.accent, expected.accent, reason: option.name);
        expect(ctx.palette.isDark, isFalse, reason: option.name);
        expect(Theme.of(ctx).brightness, Brightness.light, reason: option.name);
        expect(Theme.of(ctx).scaffoldBackgroundColor, expected.background, reason: option.name);
        // Even light themes use dark hero panels for the next-prayer card.
        expect(ctx.palette.heroStart.computeLuminance(), lessThan(0.2), reason: option.name);

        await scrollToTop(tester);
        expect(tester.widget<Text>(key('themes-preview-name')).data, option.label);
        expect(tester.widget<Text>(key('themes-preview-brightness')).data, 'Light theme');
        final preview = tester.widget<Container>(key('themes-preview-card'));
        final gradient = (preview.decoration! as BoxDecoration).gradient! as LinearGradient;
        expect(gradient.colors, [expected.heroStart, expected.heroEnd], reason: option.name);
      }

      // The final light theme (Frost) is remembered as the persisted choice.
      expect(SettingsRepository(harness.preferences).load().themePreference, AppThemePreference.frost);
      await disposeApp(tester);
    });

    testWidgets('System follows the device brightness between Teal Night and Light', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final app = AppHarnessController(initialRoute: '/settings/themes');
      final harness = await app.pump(tester);

      // Explicitly choose Rose Gold first, then switch back to System.
      final rose = key('theme-option-rose');
      await scrollTo(tester, rose);
      await tester.tap(rose);
      await settle(tester);
      expect(storedJson(harness)['themePreference'], 'rose');

      final system = key('theme-option-system');
      await scrollToTop(tester);
      await scrollTo(tester, system);
      await tester.tap(system);
      await settle(tester);
      expect(storedJson(harness)['themePreference'], 'system');

      // Device in light mode → Light theme.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await settle(tester);
      var ctx = tester.element(key('themes-screen-scroll'));
      expect(Theme.of(ctx).brightness, Brightness.light);
      expect(ctx.palette.background, SalatPalette.light.background);
      await scrollToTop(tester);
      expect(tester.widget<Text>(key('themes-preview-name')).data, 'Light');

      // Device in dark mode → Teal Night theme, even while the page is open.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await settle(tester);
      ctx = tester.element(key('themes-screen-scroll'));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(ctx.palette.background, SalatPalette.tealNight.background);
      expect(ctx.palette.backgroundAlt, SalatPalette.tealNight.backgroundAlt);
      expect(tester.widget<Text>(key('themes-preview-name')).data, 'Teal Night');
      expect(tester.widget<Text>(key('themes-preview-brightness')).data, 'Dark theme');

      // And back to light mode.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await settle(tester);
      ctx = tester.element(key('themes-screen-scroll'));
      expect(Theme.of(ctx).brightness, Brightness.light);
      expect(ctx.palette.background, SalatPalette.light.background);
      expect(storedJson(harness)['themePreference'], 'system');
      await disposeApp(tester);
    });

    testWidgets('a chosen theme is stored and pre-selected when the screen opens', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/themes',
        settings: const AppSettings(
          themePreference: AppThemePreference.desert,
          displayFontId: 'playfairDisplay',
          bodyFontId: 'lato',
        ),
      );
      await app.pump(tester);

      expect(tester.widget<Text>(key('themes-preview-name')).data, 'Desert Sand');
      expect(tester.widget<Text>(key('themes-preview-brightness')).data, 'Light theme');
      final ctx = tester.element(key('themes-screen-scroll'));
      expect(ctx.palette.background, SalatPalette.desert.background);
      expect(Theme.of(ctx).brightness, Brightness.light);
      // The font choice is untouched by the theme.
      expect(Theme.of(ctx).textTheme.headlineMedium!.fontFamily, 'PlayfairDisplay');
      expect(Theme.of(ctx).textTheme.bodyMedium!.fontFamily, 'Lato');
      // System card is not selected.
      expect(
        find.descendant(
          of: key('theme-option-system'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNothing,
      );

      final desert = key('theme-option-desert');
      await scrollTo(tester, desert);
      expect(
        find.descendant(of: desert, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('Settings hub Themes tile opens the screen and reflects the chosen theme', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      final tile = key('settings-theme-tile');
      await scrollTo(tester, tile);
      expect(
        find.descendant(of: tile, matching: find.text('System')),
        findsOneWidget,
      );
      await tester.tap(tile);
      await settle(tester);
      expect(key('themes-screen-scroll'), findsOneWidget);

      // Pick Midnight Blue and go back.
      final midnight = key('theme-option-midnight');
      await scrollTo(tester, midnight);
      await tester.tap(midnight);
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);

      expect(key('settings-scroll'), findsOneWidget);
      await scrollTo(tester, tile);
      expect(
        find.descendant(of: tile, matching: find.text('Midnight Blue')),
        findsOneWidget,
      );

      // The rest of the app now uses the Midnight Blue palette.
      await tester.tap(find.text('Home'));
      await settle(tester);
      expect(key('home-scroll'), findsOneWidget);
      final homeCtx = tester.element(key('home-scroll'));
      expect(homeCtx.palette.background, SalatPalette.midnight.background);
      expect(homeCtx.palette.backgroundAlt, SalatPalette.midnight.backgroundAlt);
      expect(Theme.of(homeCtx).brightness, Brightness.dark);
      expect(Theme.of(homeCtx).colorScheme.primary, SalatPalette.midnight.primary);
      // Hero card uses the Midnight Blue hero gradient.
      final nextCard = tester.widget<Container>(key('next-prayer-card'));
      final heroGradient =
          (nextCard.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(heroGradient.colors, [
        SalatPalette.midnight.heroStart,
        SalatPalette.midnight.heroEnd,
      ]);

      // Other tabs pick it up too.
      await tester.tap(find.text('Qibla'));
      await settle(tester);
      final qiblaCtx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(qiblaCtx).brightness, Brightness.dark);
      expect(SettingsRepository(harness.preferences).load().themePreference, AppThemePreference.midnight);
      await disposeApp(tester);
    });

    testWidgets('renders on a small screen without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/themes',
        surfaceSize: const Size(320, 568),
        settings: const AppSettings(themePreference: AppThemePreference.rose),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      await scrollTo(tester, key('theme-option-frost'));
      expect(tester.takeException(), isNull);
      await scrollTo(tester, find.textContaining('Themes recolour the whole app'));
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  });
}
