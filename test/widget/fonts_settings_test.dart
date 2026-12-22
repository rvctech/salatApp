import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/app/theme/app_fonts.dart';
import 'package:salat/core/typography/app_fonts.dart' as catalog;
import 'package:salat/features/qibla/data/compass_service.dart';
import 'package:salat/features/qibla/presentation/widgets/qibla_dial.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

void main() {
  Finder key(String value) => find.byKey(ValueKey(value));

  String previewDisplayFont(WidgetTester tester) =>
      tester.widget<Text>(key('fonts-preview-display')).style!.fontFamily!;

  String previewBodyFont(WidgetTester tester) =>
      tester.widget<Text>(key('fonts-preview-body')).style!.fontFamily!;

  group('Fonts screen', () {
    testWidgets('shows the live preview and one uniform list of fonts', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/fonts');
      await app.pump(tester);

      expect(find.text('Fonts'), findsWidgets);
      expect(find.text('Bundled offline · Arabic always uses Amiri'), findsOneWidget);
      expect(key('fonts-preview-card'), findsOneWidget);

      // Default Salat Signature pairing in the preview.
      expect(previewDisplayFont(tester), 'SpaceGrotesk');
      expect(previewBodyFont(tester), 'PlusJakartaSans');
      expect(
        find.descendant(of: key('fonts-preview-card'), matching: find.text('Salat Signature')),
        findsOneWidget,
      );
      expect(find.text('Space Grotesk · Display'), findsOneWidget);
      expect(find.text('Plus Jakarta Sans · Body'), findsOneWidget);
      expect(find.text('Amiri · Arabic'), findsOneWidget);
      expect(
        renderedTextStyle(tester, find.text('مواقيت الصلاة · الفجر ٥:١٢'))?.fontFamily,
        catalog.kArabicFontFamily,
      );

      // There is one list: the default Signature option followed by every
      // uniform font option — no separate font themes / display / body lists.
      final signature = key('font-option-signature');
      await scrollTo(tester, signature);
      expect(signature, findsOneWidget);
      expect(
        find.descendant(of: signature, matching: find.text('Salat Signature')),
        findsOneWidget,
      );
      expect(find.descendant(of: signature, matching: find.text('Default')), findsOneWidget);
      expect(
        tester.widget<Text>(key('font-option-sample-signature-display')).style!.fontFamily,
        'SpaceGrotesk',
      );
      expect(
        tester.widget<Text>(key('font-option-sample-signature-body')).style!.fontFamily,
        'PlusJakartaSans',
      );
      expect(
        find.descendant(of: signature, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );

      for (final font in catalog.kUniformFonts) {
        final card = key('font-option-${font.id}');
        await scrollTo(tester, card);
        expect(card, findsOneWidget, reason: font.id);
        final nameStyle = renderedTextStyle(
          tester,
          find.descendant(of: card, matching: find.text(font.name)),
        );
        expect(nameStyle!.fontFamily, isNot(font.family), reason: '${font.id}: name uses the app font');
        expect(
          find.descendant(of: card, matching: find.text(font.category.label)),
          findsOneWidget,
          reason: font.id,
        );
        expect(
          find.descendant(of: card, matching: find.text(font.description)),
          findsOneWidget,
          reason: font.id,
        );
        // Preview sample renders in that font.
        final sample = tester.widget<Text>(key('font-option-sample-${font.id}'));
        expect(sample.style!.fontFamily, font.family, reason: font.id);
        expect(
          find.descendant(of: card, matching: find.byIcon(Icons.check_circle_rounded)),
          findsNothing,
          reason: font.id,
        );
      }
      expect(catalog.kUniformFonts, hasLength(12));

      // Offline / Amiri note at the bottom.
      await scrollTo(tester, find.textContaining('Every font is bundled with the app'));
      expect(
        find.textContaining('The chosen font is used everywhere'),
        findsOneWidget,
      );
      expect(find.textContaining('Arabic text always stays in Amiri'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('picking a font uses it uniformly across the app and persists', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/fonts');
      final harness = await app.pump(tester);

      final poppins = key('font-option-poppins');
      await scrollTo(tester, poppins);
      await tester.tap(poppins);
      await settle(tester);

      // Persisted as one font for both display and body.
      final stored = storedJson(harness);
      expect(stored['displayFontId'], 'poppins');
      expect(stored['bodyFontId'], 'poppins');
      final reloaded = SettingsRepository(harness.preferences).load();
      expect(reloaded.displayFontId, 'poppins');
      expect(reloaded.bodyFontId, 'poppins');
      expect(reloaded.fontPair.isUniform, isTrue);

      // The selected card shows the check.
      expect(
        find.descendant(of: poppins, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );

      // The theme now uses Poppins for headings, titles, body and labels.
      final theme = Theme.of(tester.element(poppins));
      expect(theme.textTheme.headlineMedium!.fontFamily, 'Poppins');
      expect(theme.textTheme.titleMedium!.fontFamily, 'Poppins');
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Poppins');
      expect(theme.textTheme.labelLarge!.fontFamily, 'Poppins');
      expect(theme.textTheme.displayLarge!.fontFamily, 'Poppins');
      final fonts = theme.extension<SalatFonts>()!;
      expect(fonts.displayFamily, 'Poppins');
      expect(fonts.bodyFamily, 'Poppins');
      expect(fonts.arabicFamily, 'Amiri');

      // Preview updates to a single "Whole app" chip and pill.
      await scrollToTop(tester);
      expect(previewDisplayFont(tester), 'Poppins');
      expect(previewBodyFont(tester), 'Poppins');
      expect(
        find.descendant(of: key('fonts-preview-card'), matching: find.text('Poppins')),
        findsOneWidget,
      );
      expect(find.text('Poppins · Whole app'), findsOneWidget);
      expect(find.text('Poppins · Display'), findsNothing);
      expect(find.text('Space Grotesk · Display'), findsNothing);

      // Arabic stays Amiri.
      expect(
        renderedTextStyle(tester, find.text('مواقيت الصلاة · الفجر ٥:١٢'))?.fontFamily,
        'Amiri',
      );
      await disposeApp(tester);
    });

    testWidgets('display tracking follows the chosen font', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/fonts');
      await app.pump(tester);

      final playfair = key('font-option-playfairDisplay');
      await scrollTo(tester, playfair);
      await tester.tap(playfair);
      await settle(tester);
      var theme = Theme.of(tester.element(playfair));
      expect(theme.textTheme.headlineMedium!.fontFamily, 'PlayfairDisplay');
      expect(theme.textTheme.bodyMedium!.fontFamily, 'PlayfairDisplay');
      // Serif tracking −0.2: displayLarge −1.0 − 0.2, headlineMedium 0 − 0.2.
      expect(theme.textTheme.displayLarge!.letterSpacing, closeTo(-1.2, 1e-9));
      expect(theme.textTheme.headlineMedium!.letterSpacing, closeTo(-0.2, 1e-9));

      final bebas = key('font-option-bebasNeue');
      await scrollTo(tester, bebas);
      await tester.tap(bebas);
      await settle(tester);
      theme = Theme.of(tester.element(bebas));
      expect(theme.textTheme.headlineMedium!.fontFamily, 'BebasNeue');
      expect(theme.textTheme.bodyMedium!.fontFamily, 'BebasNeue');
      // Condensed tracking +0.8.
      expect(theme.textTheme.headlineMedium!.letterSpacing, closeTo(0.8, 1e-9));
      await disposeApp(tester);
    });

    testWidgets('Default button restores the Salat Signature pairing', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/fonts');
      final harness = await app.pump(tester);

      final inter = key('font-option-inter');
      await scrollTo(tester, inter);
      await tester.tap(inter);
      await settle(tester);
      expect(storedJson(harness)['bodyFontId'], 'inter');
      expect(storedJson(harness)['displayFontId'], 'inter');

      await scrollToTop(tester);
      expect(tester.widget<TextButton>(key('fonts-reset-button')).onPressed, isNotNull);
      await tester.tap(key('fonts-reset-button'));
      await settle(tester);

      final stored = storedJson(harness);
      expect(stored['displayFontId'], 'spaceGrotesk');
      expect(stored['bodyFontId'], 'plusJakartaSans');
      expect(previewDisplayFont(tester), 'SpaceGrotesk');
      expect(previewBodyFont(tester), 'PlusJakartaSans');
      expect(
        find.descendant(of: key('fonts-preview-card'), matching: find.text('Salat Signature')),
        findsOneWidget,
      );
      expect(find.text('Space Grotesk · Display'), findsOneWidget);
      expect(find.text('Plus Jakarta Sans · Body'), findsOneWidget);
      // Nothing left to reset.
      expect(tester.widget<TextButton>(key('fonts-reset-button')).onPressed, isNull);
      await disposeApp(tester);
    });

    testWidgets('a mixed pair saved by an older build is shown and can be unified', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/fonts',
        settings: const AppSettings(
          displayFontId: 'poppins',
          bodyFontId: 'lato',
        ),
      );
      final harness = await app.pump(tester);

      expect(previewDisplayFont(tester), 'Poppins');
      expect(previewBodyFont(tester), 'Lato');
      expect(
        find.descendant(of: key('fonts-preview-card'), matching: find.text('Poppins + Lato')),
        findsOneWidget,
      );
      expect(find.text('Poppins · Display'), findsOneWidget);
      expect(find.text('Lato · Body'), findsOneWidget);

      // Neither the signature nor a single font is selected.
      final signature = key('font-option-signature');
      await scrollTo(tester, signature);
      expect(
        find.descendant(of: signature, matching: find.byIcon(Icons.check_circle_rounded)),
        findsNothing,
      );
      final lato = key('font-option-lato');
      await scrollTo(tester, lato);
      expect(
        find.descendant(of: lato, matching: find.byIcon(Icons.check_circle_rounded)),
        findsNothing,
      );

      // Tapping a font makes the whole app uniform with it.
      await tester.tap(lato);
      await settle(tester);
      expect(storedJson(harness)['displayFontId'], 'lato');
      expect(storedJson(harness)['bodyFontId'], 'lato');
      await scrollToTop(tester);
      expect(
        find.descendant(of: key('fonts-preview-card'), matching: find.text('Lato')),
        findsOneWidget,
      );
      expect(find.text('Lato · Whole app'), findsOneWidget);
      await disposeApp(tester);
    });
  });

  group('Fonts across the app', () {
    testWidgets('Settings hub Fonts tile shows the summary and opens the screen', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      final tile = key('settings-fonts-tile');
      await scrollTo(tester, tile);
      expect(tile, findsOneWidget);
      expect(
        find.descendant(of: tile, matching: find.text('Fonts')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('Salat Signature')),
        findsOneWidget,
      );

      await tester.tap(tile);
      await settle(tester);
      expect(key('fonts-screen-scroll'), findsOneWidget);

      // Pick Montserrat and go back to the hub: the tile shows it.
      final montserrat = key('font-option-montserrat');
      await scrollTo(tester, montserrat);
      await tester.tap(montserrat);
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);

      expect(key('settings-scroll'), findsOneWidget);
      await scrollTo(tester, tile);
      expect(
        find.descendant(of: tile, matching: find.text('Montserrat')),
        findsOneWidget,
      );
      expect(storedJson(harness)['displayFontId'], 'montserrat');
      expect(storedJson(harness)['bodyFontId'], 'montserrat');
      await disposeApp(tester);
    });

    testWidgets('chosen font is used by the Home screen', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(
          displayFontId: 'playfairDisplay',
          bodyFontId: 'playfairDisplay',
        ),
      );
      await app.pump(tester);

      // Hero time, countdown and body copy all use the chosen font.
      final nextTime = tester.widget<Text>(key('next-prayer-time'));
      expect(nextTime.style!.fontFamily, 'PlayfairDisplay');
      final gregorian = tester.widget<Text>(key('home-gregorian-date'));
      expect(gregorian.style!.fontFamily, 'PlayfairDisplay');
      final countdown = tester.widget<Text>(key('countdown-text'));
      expect(countdown.style!.fontFamily, 'PlayfairDisplay');

      final theme = Theme.of(tester.element(key('home-scroll')));
      expect(theme.textTheme.headlineMedium!.fontFamily, 'PlayfairDisplay');
      expect(theme.textTheme.labelLarge!.fontFamily, 'PlayfairDisplay');
      expect(theme.extension<SalatFonts>()!.bodyFamily, 'PlayfairDisplay');

      // Arabic text stays Amiri.
      expect(
        renderedTextStyle(tester, find.text('مواقيت الصلاة').first)?.fontFamily,
        'Amiri',
      );

      // Prayer rows in the Times tab use the chosen font too.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Times'),
        ),
      );
      await settle(tester);
      await scrollTo(tester, key('prayer-time-dhuhr'));
      expect(
        tester.widget<Text>(key('prayer-time-dhuhr')).style!.fontFamily,
        'PlayfairDisplay',
      );
      await disposeApp(tester);
    });

    testWidgets('chosen font flows through the Qibla tab and its painted dial', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(
        initialRoute: '/qibla',
        compass: compass,
        settings: const AppSettings(
          displayFontId: 'oswald',
          bodyFontId: 'oswald',
        ),
      );
      await app.pump(tester);

      expect(
        tester.widget<Text>(key('qibla-bearing-text')).style!.fontFamily,
        'Oswald',
      );
      final theme = Theme.of(tester.element(key('qibla-scroll')));
      expect(theme.textTheme.titleMedium!.fontFamily, 'Oswald');
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Oswald');
      // The dial painter receives the active display family, so the painted
      // cardinal letters use it too.
      final dialPaint = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter is QiblaDialPainter,
        ),
      );
      expect((dialPaint.painter! as QiblaDialPainter).displayFamily, 'Oswald');
      await disposeApp(tester);
    });

    testWidgets('Fonts screen renders on a small screen without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/fonts',
        surfaceSize: const Size(320, 568),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      await scrollTo(tester, key('font-option-patrickHand'));
      expect(tester.takeException(), isNull);
      await scrollTo(tester, find.textContaining('Every font is bundled with the app'));
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  });
}
