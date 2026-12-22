import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/core/typography/app_fonts.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppFont catalog', () {
    test('contains every bundled family with unique ids and names', () {
      expect(kAppFonts, hasLength(14));
      expect(kAppFonts.map((f) => f.id).toSet(), hasLength(kAppFonts.length));
      expect(kAppFonts.map((f) => f.family).toSet(), hasLength(kAppFonts.length));
      for (final font in kAppFonts) {
        expect(font.id, isNotEmpty);
        expect(font.name, isNotEmpty);
        expect(font.family, isNotEmpty);
        expect(font.description, isNotEmpty);
        expect(font.weights, isNotEmpty, reason: font.id);
        // Every family provides a regular/medium weight. Multi-weight families
        // also ship a bold weight (Bebas Neue and Patrick Hand are single-weight).
        expect(
          font.weights.contains(400) || font.weights.contains(500),
          isTrue,
          reason: font.id,
        );
        if (font.weights.length > 1) {
          expect(font.weights.any((w) => w >= 700), isTrue, reason: font.id);
        }
      }
    });

    test('includes the default families and all user-requested fonts', () {
      final ids = kAppFonts.map((f) => f.id).toSet();
      expect(ids, containsAll([
        kDefaultDisplayFontId,
        kDefaultBodyFontId,
        'inter',
        'poppins',
        'montserrat',
        'oswald',
        'playfairDisplay',
        'lato',
        'raleway',
        'nunito',
        'rubik',
        'bebasNeue',
        'playpenSans',
        'patrickHand',
      ]));
      final names = kAppFonts.map((f) => f.name).toSet();
      expect(names, containsAll([
        'Space Grotesk',
        'Plus Jakarta Sans',
        'Inter',
        'Poppins',
        'Montserrat',
        'Oswald',
        'Playfair Display',
        'Lato',
        'Raleway',
        'Nunito',
        'Rubik',
        'Bebas Neue',
        'Playpen Sans',
        'Patrick Hand',
      ]));
    });

    test('defaults resolve and unknown ids fall back safely', () {
      expect(appFontById(kDefaultDisplayFontId).name, 'Space Grotesk');
      expect(appFontById(kDefaultBodyFontId).name, 'Plus Jakarta Sans');
      expect(appFontById('does-not-exist').id, kDefaultDisplayFontId);
      expect(appFontById(null).id, kDefaultDisplayFontId);
      expect(appFontOrNull('lato')?.family, 'Lato');
      expect(appFontOrNull('nope'), isNull);
      expect(isKnownFontId('playfairDisplay'), isTrue);
      expect(isKnownFontId('comic-sans'), isFalse);
      expect(isKnownFontId(null), isFalse);
      expect(kArabicFontFamily, 'Amiri');
      expect(kSalatSignatureName, 'Salat Signature');
    });

    test('uniform fonts exclude the two Salat Signature defaults', () {
      final uniformIds = kUniformFonts.map((f) => f.id).toList();
      expect(kUniformFonts, hasLength(kAppFonts.length - 2));
      expect(uniformIds, isNot(contains(kDefaultDisplayFontId)));
      expect(uniformIds, isNot(contains(kDefaultBodyFontId)));
      expect(uniformIds, containsAll([
        'inter',
        'poppins',
        'montserrat',
        'oswald',
        'playfairDisplay',
        'lato',
        'raleway',
        'nunito',
        'rubik',
        'bebasNeue',
        'playpenSans',
        'patrickHand',
      ]));
      // Every kAppFonts entry is reachable: either as the signature or uniform.
      expect(
        {...uniformIds, kDefaultDisplayFontId, kDefaultBodyFontId},
        kAppFonts.map((f) => f.id).toSet(),
      );
    });

    test('condensed and serif faces carry display tracking adjustments', () {
      expect(appFontOrNull('oswald')!.tracking, greaterThan(0));
      expect(appFontOrNull('bebasNeue')!.tracking, greaterThan(0));
      expect(appFontOrNull('playfairDisplay')!.tracking, lessThan(0));
      expect(appFontOrNull('inter')!.tracking, 0);
    });

    test('every bundled font file referenced by the catalog exists', () {
      for (final font in kAppFonts) {
        for (final weight in font.weights) {
          final file = File('${font.assetPrefix}-$weight.ttf');
          expect(file.existsSync(), isTrue, reason: file.path);
          expect(file.lengthSync(), greaterThan(10000), reason: file.path);
        }
        final licence = File('assets/fonts/OFL-${font.family}.txt');
        expect(licence.existsSync(), isTrue, reason: licence.path);
      }
    });

    test('attribution names every bundled family', () {
      for (final font in kAppFonts) {
        expect(kFontsAttribution, contains(font.name));
      }
      expect(kFontsAttribution, contains('Amiri'));
      expect(kFontsAttribution, contains('SIL Open Font License'));
    });
  });

  group('AppFontPair', () {
    test('defaults to the Salat Signature pair', () {
      const pair = AppFontPair();
      expect(pair.displayId, kDefaultDisplayFontId);
      expect(pair.bodyId, kDefaultBodyFontId);
      expect(pair.display.name, 'Space Grotesk');
      expect(pair.body.name, 'Plus Jakarta Sans');
      expect(pair.displayFamily, 'SpaceGrotesk');
      expect(pair.bodyFamily, 'PlusJakartaSans');
      expect(pair.isSignature, isTrue);
      expect(pair.isUniform, isFalse);
      expect(pair.summary, 'Salat Signature');
    });

    test('uniform() uses one font for both display and body', () {
      final pair = AppFontPair.uniform('inter');
      expect(pair.displayId, 'inter');
      expect(pair.bodyId, 'inter');
      expect(pair.isUniform, isTrue);
      expect(pair.isSignature, isFalse);
      expect(pair.displayFamily, 'Inter');
      expect(pair.bodyFamily, 'Inter');
      expect(pair.summary, 'Inter');
      expect(AppFontPair.uniform('bebasNeue').summary, 'Bebas Neue');
    });

    test('a mixed legacy pair is still supported and labelled clearly', () {
      const mix = AppFontPair(displayId: 'poppins', bodyId: 'lato');
      expect(mix.isUniform, isFalse);
      expect(mix.isSignature, isFalse);
      expect(mix.summary, 'Poppins + Lato');
      expect(mix.displayFamily, 'Poppins');
      expect(mix.bodyFamily, 'Lato');
    });

    test('validated substitutes defaults for unknown ids', () {
      final valid = AppFontPair.validated('playfairDisplay', 'lato');
      expect(valid.displayId, 'playfairDisplay');
      expect(valid.bodyId, 'lato');

      final unknown = AppFontPair.validated('nope', 'also-nope');
      expect(unknown, const AppFontPair());

      final nulls = AppFontPair.validated(null, null);
      expect(nulls, const AppFontPair());

      // Any known font is valid for both slots now that fonts are uniform.
      final bebas = AppFontPair.validated('bebasNeue', 'bebasNeue');
      expect(bebas.displayId, 'bebasNeue');
      expect(bebas.bodyId, 'bebasNeue');
      expect(bebas.isUniform, isTrue);
    });

    test('equality and hashCode are value based', () {
      const a = AppFontPair(displayId: 'oswald', bodyId: 'oswald');
      final b = AppFontPair.uniform('oswald');
      const c = AppFontPair(displayId: 'oswald', bodyId: 'rubik');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('oswald'));
    });

    test('fontStyleSummary mirrors the pair summary', () {
      expect(fontStyleSummary(const AppFontPair()), 'Salat Signature');
      expect(fontStyleSummary(AppFontPair.uniform('nunito')), 'Nunito');
      expect(
        fontStyleSummary(const AppFontPair(displayId: 'poppins', bodyId: 'lato')),
        'Poppins + Lato',
      );
    });
  });

  group('Settings integration', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('AppSettings defaults, JSON round-trip and validation', () {
      const defaults = AppSettings();
      expect(defaults.displayFontId, kDefaultDisplayFontId);
      expect(defaults.bodyFontId, kDefaultBodyFontId);
      expect(defaults.fontPair, const AppFontPair());
      expect(defaults.toJson()['displayFontId'], 'spaceGrotesk');
      expect(defaults.toJson()['bodyFontId'], 'plusJakartaSans');

      const uniform = AppSettings(displayFontId: 'inter', bodyFontId: 'inter');
      final decoded = jsonDecode(jsonEncode(uniform.toJson())) as Map<String, dynamic>;
      final restored = AppSettings.fromJson(decoded);
      expect(restored.displayFontId, 'inter');
      expect(restored.bodyFontId, 'inter');
      expect(restored.toJson(), uniform.toJson());
      expect(restored.fontPair, AppFontPair.uniform('inter'));

      // Unknown ids fall back to defaults.
      final invalid = AppSettings.fromJson({
        'displayFontId': 'comic-sans',
        'bodyFontId': 'also-missing',
      });
      expect(invalid.displayFontId, kDefaultDisplayFontId);
      expect(invalid.bodyFontId, kDefaultBodyFontId);

      final wrongTypes = AppSettings.fromJson({
        'displayFontId': 42,
        'bodyFontId': ['lato'],
      });
      expect(wrongTypes.displayFontId, kDefaultDisplayFontId);
      expect(wrongTypes.bodyFontId, kDefaultBodyFontId);

      // A legacy mixed pair (Poppins display + Lato body) still loads.
      final legacy = AppSettings.fromJson({
        'displayFontId': 'poppins',
        'bodyFontId': 'lato',
      });
      expect(legacy.displayFontId, 'poppins');
      expect(legacy.bodyFontId, 'lato');
    });

    test('copyWith validates ids and keeps existing values when omitted', () {
      const base = AppSettings(displayFontId: 'oswald', bodyFontId: 'oswald');
      expect(base.copyWith(displayFontId: 'nope').displayFontId, kDefaultDisplayFontId);
      expect(base.copyWith(bodyFontId: 'nope').bodyFontId, kDefaultBodyFontId);
      expect(base.copyWith(displayFontId: 'inter').displayFontId, 'inter');
      expect(base.copyWith().displayFontId, 'oswald');
    });

    test('SettingsController.setFont applies one font uniformly and persists', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsControllerProvider.notifier);

      expect(container.read(fontPairProvider), const AppFontPair());

      controller.setFont('inter');
      await Future<void>.delayed(Duration.zero);
      var settings = container.read(settingsControllerProvider);
      expect(settings.displayFontId, 'inter');
      expect(settings.bodyFontId, 'inter');
      expect(settings.fontPair, AppFontPair.uniform('inter'));
      expect(container.read(fontPairProvider).summary, 'Inter');

      var reloaded = SettingsRepository(prefs).load();
      expect(reloaded.displayFontId, 'inter');
      expect(reloaded.bodyFontId, 'inter');

      // Every bundled family can be chosen, including display-style faces.
      for (final font in kUniformFonts) {
        controller.setFont(font.id);
        await Future<void>.delayed(Duration.zero);
        expect(container.read(fontPairProvider).isUniform, isTrue, reason: font.id);
        expect(container.read(fontPairProvider).summary, font.name, reason: font.id);
      }

      // Unknown ids fall back to the default font (both slots).
      controller.setFont('unknown-font');
      await Future<void>.delayed(Duration.zero);
      settings = container.read(settingsControllerProvider);
      expect(settings.displayFontId, kDefaultDisplayFontId);
      expect(settings.bodyFontId, kDefaultDisplayFontId);

      // The Signature action restores the default pairing.
      controller.applySignatureFont();
      await Future<void>.delayed(Duration.zero);
      settings = container.read(settingsControllerProvider);
      expect(settings.displayFontId, kDefaultDisplayFontId);
      expect(settings.bodyFontId, kDefaultBodyFontId);
      expect(container.read(fontPairProvider).isSignature, isTrue);
      reloaded = SettingsRepository(prefs).load();
      expect(reloaded.fontPair.isSignature, isTrue);
    });

    test('a legacy mixed pair can be unified or kept until the user picks', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      container.read(settingsControllerProvider.notifier);
      // Simulate settings loaded from an older build.
      final legacy = SettingsRepository(prefs);
      await legacy.save(
        const AppSettings(displayFontId: 'poppins', bodyFontId: 'lato'),
      );
      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container2.dispose);
      expect(container2.read(fontPairProvider).summary, 'Poppins + Lato');
      container2.read(settingsControllerProvider.notifier).setFont('nunito');
      expect(container2.read(fontPairProvider), AppFontPair.uniform('nunito'));
    });

    test('font choice is independent from theme and time format', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsControllerProvider.notifier);

      controller.setFont('playfairDisplay');
      controller.setThemePreference(AppThemePreference.tealNight);
      controller.setTimeFormat(TimeFormatPreference.twentyFourHour);
      await Future<void>.delayed(Duration.zero);

      final settings = container.read(settingsControllerProvider);
      expect(settings.displayFontId, 'playfairDisplay');
      expect(settings.bodyFontId, 'playfairDisplay');
      expect(settings.themePreference, AppThemePreference.tealNight);
      expect(settings.use24Hour, isTrue);
    });
  });
}
