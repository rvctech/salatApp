import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:shared_preferences/shared_preferences.dart';

SavedLocation _loc(String id, String name) => SavedLocation(
  id: id,
  displayName: name,
  country: 'Kenya',
  countryCode: 'KE',
  latitude: -1.0,
  longitude: 36.0,
  timeZoneId: 'Africa/Nairobi',
  source: LocationSource.manual,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSettings defaults', () {
    test('match the documented product defaults', () {
      const settings = AppSettings();
      expect(settings.themePreference, AppThemePreference.system);
      expect(settings.timeFormat, TimeFormatPreference.twelveHour);
      expect(settings.use24Hour, isFalse);
      expect(settings.weekStart, WeekStartPreference.monday);
      expect(settings.showSunrise, isTrue);
      expect(settings.hijriOffset, 0);
      expect(settings.calculation.methodId, 'mwl');
      expect(settings.calculation.asrMethod, AsrMethod.standard);
      expect(
        settings.calculation.highLatitudeRule,
        HighLatitudeRuleOption.automatic,
      );
      expect(settings.calculation.adjustments, const PrayerAdjustments());
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.reminders, isEmpty);
      expect(settings.onboardingComplete, isFalse);
      expect(settings.activeLocation, SavedLocation.nairobiDefault);
      expect(settings.savedLocations, isEmpty);
      expect(settings.languageCode, 'en');
    });

    test('computed reminder helpers', () {
      const settings = AppSettings();
      // The map is sparse, but missing prayers fall back to "all five on at
      // prayer time", so selecting a single prayer override never silently
      // disables the others.
      expect(settings.reminderFor(Prayer.fajr), AppSettings.defaultReminder);
      expect(AppSettings.defaultReminder.enabled, isTrue);
      expect(settings.enabledReminderCount, 5);
      expect(settings.hasEnabledReminders, isFalse);
      expect(
        settings.copyWith(notificationsEnabled: true).hasEnabledReminders,
        isTrue,
      );
      final partial = settings.withReminder(
        Prayer.fajr,
        const PrayerReminder(enabled: false),
      );
      expect(partial.reminderFor(Prayer.fajr).enabled, isFalse);
      expect(partial.reminderFor(Prayer.isha), AppSettings.defaultReminder);
      expect(partial.enabledReminderCount, 4);
      expect(partial.hasEnabledReminders, isFalse);
      expect(
        partial.copyWith(notificationsEnabled: true).hasEnabledReminders,
        isTrue,
      );
      final noneEnabled = settings.copyWith(
        notificationsEnabled: true,
        reminders: {
          for (final prayer in Prayer.salahPrayers)
            prayer: const PrayerReminder(enabled: false),
        },
      );
      expect(noneEnabled.enabledReminderCount, 0);
      expect(noneEnabled.hasEnabledReminders, isFalse);
    });

    test('copyWith clamps the Hijri offset', () {
      expect(const AppSettings().copyWith(hijriOffset: 5).hijriOffset, 2);
      expect(const AppSettings().copyWith(hijriOffset: -5).hijriOffset, -2);
      expect(const AppSettings().copyWith(hijriOffset: 1).hijriOffset, 1);
    });
  });

  group('AppSettings JSON', () {
    final full = AppSettings(
      themePreference: AppThemePreference.tealNight,
      timeFormat: TimeFormatPreference.twentyFourHour,
      weekStart: WeekStartPreference.saturday,
      showSunrise: false,
      hijriOffset: -2,
      calculation: const PrayerCalculationConfig(
        methodId: 'isna',
        asrMethod: AsrMethod.hanafi,
        highLatitudeRule: HighLatitudeRuleOption.middleOfTheNight,
        adjustments: PrayerAdjustments(fajr: 3, isha: -4, sunrise: 1),
      ),
      notificationsEnabled: true,
      reminders: {
        Prayer.fajr: const PrayerReminder(
          minutesBefore: 10,
          style: ReminderStyle.vibrate,
        ),
        Prayer.isha: const PrayerReminder(
          enabled: false,
          minutesBefore: 30,
          style: ReminderStyle.silent,
        ),
      },
      onboardingComplete: true,
      activeLocation: _loc('a', 'Mombasa').copyWith(updatedAt: DateTime.utc(2026, 1, 2)),
      savedLocations: [_loc('b', 'Kisumu'), _loc('c', 'Nakuru')],
      languageCode: 'en',
    );

    test('round-trips every field', () {
      final decoded = jsonDecode(jsonEncode(full.toJson())) as Map<String, dynamic>;
      final restored = AppSettings.fromJson(decoded);
      expect(restored.toJson(), full.toJson());
      expect(restored.activeLocation, full.activeLocation);
      expect(restored.savedLocations, full.savedLocations);
      expect(restored.calculation, full.calculation);
      expect(restored.reminders, full.reminders);
      expect(restored.use24Hour, isTrue);
      expect(restored.hijriOffset, -2);
    });

    test('fromJson tolerates an empty or unrelated map', () {
      expect(AppSettings.fromJson(const {}).toJson(), const AppSettings().toJson());
      expect(
        AppSettings.fromJson({'unknown': 42, 'chapter': 'x'}).toJson(),
        const AppSettings().toJson(),
      );
    });

    test('invalid enum names and wrong field types fall back to defaults', () {
      final restored = AppSettings.fromJson({
        'themePreference': 'neon',
        'timeFormat': 'martian',
        'weekStart': 'friday',
        'showSunrise': 'yes',
        'hijriOffset': 'two',
        'notificationsEnabled': 1,
        'onboardingComplete': 'done',
        'languageCode': 7,
        'calculation': 'not-a-map',
      });
      expect(restored.themePreference, AppThemePreference.system);
      expect(restored.timeFormat, TimeFormatPreference.twelveHour);
      expect(restored.weekStart, WeekStartPreference.monday);
      expect(restored.showSunrise, isTrue);
      expect(restored.hijriOffset, 0);
      expect(restored.notificationsEnabled, isFalse);
      expect(restored.onboardingComplete, isFalse);
      expect(restored.languageCode, 'en');
      expect(restored.calculation, const PrayerCalculationConfig());
    });

    test('hijri offset is rounded and clamped on load', () {
      expect(AppSettings.fromJson({'hijriOffset': 99}).hijriOffset, 2);
      expect(AppSettings.fromJson({'hijriOffset': -99}).hijriOffset, -2);
      expect(AppSettings.fromJson({'hijriOffset': 1.6}).hijriOffset, 2);
      expect(AppSettings.fromJson({'hijriOffset': -1.4}).hijriOffset, -1);
    });

    test('partial calculation settings keep defaults for missing keys', () {
      final restored = AppSettings.fromJson({
        'calculation': {
          'methodId': 'karachi',
          'asrMethod': 'hanafi',
          'highLatitudeRule': 'bogus',
          'adjustments': {'fajr': 2, 'asr': 99, 'maghrib': 'x'},
        },
      });
      expect(restored.calculation.methodId, 'karachi');
      expect(restored.calculation.asrMethod, AsrMethod.hanafi);
      expect(restored.calculation.highLatitudeRule, HighLatitudeRuleOption.automatic);
      expect(restored.calculation.adjustments.fajr, 2);
      expect(restored.calculation.adjustments.asr, 30);
      expect(restored.calculation.adjustments.maghrib, 0);
    });

    test('reminders ignore unknown prayers and clamp values', () {
      final restored = AppSettings.fromJson({
        'reminders': {
          'fajr': {'enabled': false, 'minutesBefore': 999, 'style': 'vibrate'},
          'asr': {'minutesBefore': -10, 'style': 'disco', 'enabled': 'no'},
          'sunrise': {'enabled': true},
          'tahajjud': {'enabled': true},
          'maghrib': 'not-a-map',
        },
      });
      expect(restored.reminders.keys, [Prayer.fajr, Prayer.asr]);
      expect(restored.reminderFor(Prayer.fajr).enabled, isFalse);
      expect(restored.reminderFor(Prayer.fajr).minutesBefore, 120);
      expect(restored.reminderFor(Prayer.fajr).style, ReminderStyle.vibrate);
      expect(restored.reminderFor(Prayer.asr).minutesBefore, 0);
      expect(restored.reminderFor(Prayer.asr).style, ReminderStyle.sound);
      expect(restored.reminderFor(Prayer.asr).enabled, isTrue);
      expect(restored.reminders.containsKey(Prayer.sunrise), isFalse);
    });

    test('malformed locations fall back safely', () {
      final restored = AppSettings.fromJson({
        'activeLocation': {'id': 123, 'displayName': null},
        'savedLocations': [
          'nope',
          {'id': 'bad'},
          42,
          _loc('b', 'Kisumu').toJson(),
          _loc('b', 'Kisumu').toJson(),
        ],
      });
      expect(restored.activeLocation, SavedLocation.nairobiDefault);
      expect(restored.savedLocations.map((l) => l.id), ['b', 'b']);
      expect(restored.savedLocations.first.displayName, 'Kisumu');
    });

    test('saved locations never repeat the active location', () {
      final restored = AppSettings.fromJson({
        'activeLocation': _loc('a', 'Mombasa').toJson(),
        'savedLocations': [
          _loc('a', 'Mombasa').toJson(),
          _loc('b', 'Kisumu').toJson(),
        ],
      });
      expect(restored.savedLocations.map((l) => l.id), ['b']);
    });
  });

  group('PrayerReminder and PrayerAdjustments', () {
    test('PrayerReminder copyWith clamps minutesBefore', () {
      const reminder = PrayerReminder();
      expect(reminder.copyWith(minutesBefore: 500).minutesBefore, 120);
      expect(reminder.copyWith(minutesBefore: -5).minutesBefore, 0);
      expect(reminder.copyWith(minutesBefore: 30).minutesBefore, 30);
      expect(reminder.copyWith(enabled: false).enabled, isFalse);
      expect(reminder.copyWith(style: ReminderStyle.silent).style, ReminderStyle.silent);
      // Original is immutable.
      expect(reminder.minutesBefore, 0);
      expect(reminder.enabled, isTrue);
      expect(reminder.isAtPrayerTime, isTrue);
      expect(reminder.copyWith(minutesBefore: 5).isAtPrayerTime, isFalse);
    });

    test('PrayerReminder JSON round-trip and fromJson fallbacks', () {
      const reminder = PrayerReminder(
        enabled: false,
        minutesBefore: 15,
        style: ReminderStyle.vibrate,
      );
      expect(PrayerReminder.fromJson(reminder.toJson()), reminder);
      expect(PrayerReminder.fromJson(null), const PrayerReminder());
      expect(
        PrayerReminder.fromJson({'minutesBefore': 1000, 'style': 'nope'}),
        const PrayerReminder(minutesBefore: 120, style: ReminderStyle.sound),
      );
    });

    test('ReminderStyle lookup', () {
      expect(ReminderStyle.fromId('sound'), ReminderStyle.sound);
      expect(ReminderStyle.fromId('vibrate'), ReminderStyle.vibrate);
      expect(ReminderStyle.fromId('silent'), ReminderStyle.silent);
      expect(ReminderStyle.fromId(null), ReminderStyle.sound);
      expect(ReminderStyle.fromId('other'), ReminderStyle.sound);
      for (final style in ReminderStyle.values) {
        expect(style.label, isNotEmpty);
        expect(style.description, isNotEmpty);
      }
    });

    test('PrayerAdjustments clamps, reports modification and caches', () {
      var adjustments = const PrayerAdjustments();
      expect(adjustments.isModified, isFalse);
      expect(adjustments.cacheToken, '0,0,0,0,0,0');

      adjustments = adjustments.withAdjustment(Prayer.fajr, 5);
      expect(adjustments.fajr, 5);
      expect(adjustments.isModified, isTrue);
      expect(adjustments.forPrayer(Prayer.fajr), 5);
      expect(adjustments.cacheToken, '5,0,0,0,0,0');

      adjustments = adjustments.withAdjustment(Prayer.isha, -99);
      expect(adjustments.isha, -30);
      adjustments = adjustments.withAdjustment(Prayer.isha, 99);
      expect(adjustments.isha, 30);
      expect(adjustments.forPrayer(Prayer.sunrise), 0);
      expect(adjustments.forPrayer(Prayer.dhuhr), 0);
      expect(adjustments.forPrayer(Prayer.asr), 0);
      expect(adjustments.forPrayer(Prayer.maghrib), 0);
    });

    test('PrayerAdjustments JSON round-trip and fallbacks', () {
      const adjustments = PrayerAdjustments(
        fajr: -3,
        sunrise: 1,
        dhuhr: 2,
        asr: 3,
        maghrib: 4,
        isha: 5,
      );
      expect(PrayerAdjustments.fromJson(adjustments.toJson()), adjustments);
      expect(PrayerAdjustments.fromJson(null), const PrayerAdjustments());
      final clamped = PrayerAdjustments.fromJson({
        'fajr': 100,
        'isha': -100,
        'dhuhr': 1.4,
      });
      expect(clamped.fajr, 30);
      expect(clamped.isha, -30);
      expect(clamped.dhuhr, 1);
    });
  });

  group('SettingsRepository', () {
    late SharedPreferences prefs;
    late SettingsRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repository = SettingsRepository(prefs);
    });

    test('loads defaults when nothing is stored', () {
      expect(repository.load().toJson(), const AppSettings().toJson());
    });

    test('save then load round-trips', () async {
      final settings = const AppSettings(
        themePreference: AppThemePreference.light,
        timeFormat: TimeFormatPreference.twentyFourHour,
        hijriOffset: 1,
        onboardingComplete: true,
      );
      await repository.save(settings);
      final loaded = repository.load();
      expect(loaded.toJson(), settings.toJson());
      expect(loaded.themePreference, AppThemePreference.light);
      expect(loaded.use24Hour, isTrue);
      expect(loaded.hijriOffset, 1);
    });

    test('corrupt JSON falls back to defaults instead of throwing', () async {
      await prefs.setString(SettingsRepository.storageKey, '{not valid json');
      expect(repository.load().toJson(), const AppSettings().toJson());

      await prefs.setString(SettingsRepository.storageKey, '[1, 2, 3]');
      expect(repository.load().toJson(), const AppSettings().toJson());

      await prefs.setString(SettingsRepository.storageKey, '');
      expect(repository.load().toJson(), const AppSettings().toJson());
    });

    test('clear removes stored settings', () async {
      await repository.save(const AppSettings(onboardingComplete: true));
      await repository.clear();
      expect(repository.load().onboardingComplete, isFalse);
      expect(prefs.getString(SettingsRepository.storageKey), isNull);
    });
  });

  group('SettingsController', () {
    late SharedPreferences prefs;

    Future<ProviderContainer> makeContainer({AppSettings? initial}) async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      if (initial != null) {
        await SettingsRepository(prefs).save(initial);
      }
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> flush() => Future<void>.delayed(Duration.zero);

    test('builds from stored settings', () async {
      final container = await makeContainer(
        initial: const AppSettings(
          onboardingComplete: true,
          themePreference: AppThemePreference.tealNight,
        ),
      );
      final settings = container.read(settingsControllerProvider);
      expect(settings.onboardingComplete, isTrue);
      expect(settings.themePreference, AppThemePreference.tealNight);
      expect(container.read(themePreferenceProvider), AppThemePreference.tealNight);
      expect(container.read(use24HourProvider), isFalse);
      expect(container.read(hijriOffsetProvider), 0);
      expect(container.read(showSunriseProvider), isTrue);
    });

    test('every setter updates state and persists it', () async {
      final container = await makeContainer();
      final controller = container.read(settingsControllerProvider.notifier);

      controller.setThemePreference(AppThemePreference.light);
      controller.setTimeFormat(TimeFormatPreference.twentyFourHour);
      controller.setWeekStart(WeekStartPreference.sunday);
      controller.setHijriOffset(9);
      controller.setShowSunrise(false);
      controller.setCalculationMethod('isna');
      controller.setAsrMethod(AsrMethod.hanafi);
      controller.setHighLatitudeRule(HighLatitudeRuleOption.twilightAngle);
      controller.setAdjustment(Prayer.fajr, 4);
      controller.setNotificationsEnabled(true);
      controller.setPrayerReminder(
        Prayer.maghrib,
        const PrayerReminder(minutesBefore: 10, style: ReminderStyle.vibrate),
      );
      controller.completeOnboarding();
      await flush();

      final state = container.read(settingsControllerProvider);
      expect(state.themePreference, AppThemePreference.light);
      expect(state.use24Hour, isTrue);
      expect(state.weekStart, WeekStartPreference.sunday);
      expect(state.hijriOffset, 2);
      expect(state.showSunrise, isFalse);
      expect(state.calculation.methodId, 'isna');
      expect(state.calculation.asrMethod, AsrMethod.hanafi);
      expect(
        state.calculation.highLatitudeRule,
        HighLatitudeRuleOption.twilightAngle,
      );
      expect(state.calculation.adjustments.fajr, 4);
      expect(state.notificationsEnabled, isTrue);
      expect(state.reminderFor(Prayer.maghrib).minutesBefore, 10);
      expect(state.reminderFor(Prayer.maghrib).style, ReminderStyle.vibrate);
      expect(state.onboardingComplete, isTrue);

      // Selectors see the same state.
      expect(container.read(use24HourProvider), isTrue);
      expect(container.read(hijriOffsetProvider), 2);
      expect(container.read(showSunriseProvider), isFalse);
      expect(container.read(calculationConfigProvider).methodId, 'isna');

      // Persisted JSON reloads to the same state.
      final reloaded = SettingsRepository(prefs).load();
      expect(reloaded.toJson(), state.toJson());
    });

    test('resetAdjustments clears every adjustment', () async {
      final container = await makeContainer(
        initial: const AppSettings(
          calculation: PrayerCalculationConfig(
            adjustments: PrayerAdjustments(fajr: 2, isha: -3),
          ),
        ),
      );
      final controller = container.read(settingsControllerProvider.notifier);
      expect(container.read(calculationConfigProvider).adjustments.isModified, isTrue);
      controller.resetAdjustments();
      await flush();
      expect(
        container.read(calculationConfigProvider).adjustments,
        const PrayerAdjustments(),
      );
    });

    test('setAdjustment clamps to the supported range', () async {
      final container = await makeContainer();
      final controller = container.read(settingsControllerProvider.notifier);
      controller.setAdjustment(Prayer.dhuhr, 99);
      expect(container.read(calculationConfigProvider).adjustments.dhuhr, 30);
      controller.setAdjustment(Prayer.dhuhr, -99);
      expect(container.read(calculationConfigProvider).adjustments.dhuhr, -30);
    });

    test('setActiveLocation keeps the previous manual location as saved', () async {
      final container = await makeContainer();
      final controller = container.read(settingsControllerProvider.notifier);
      final mombasa = _loc('mombasa', 'Mombasa');
      final kisumu = _loc('kisumu', 'Kisumu');
      final nakuru = _loc('nakuru', 'Nakuru');

      // Leaving the default location does not save the default as a favourite.
      controller.setActiveLocation(mombasa);
      var settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation, mombasa);
      expect(settings.savedLocations, isEmpty);

      // Switching away from Mombasa keeps it for quick switching.
      controller.setActiveLocation(kisumu);
      settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation, kisumu);
      expect(settings.savedLocations.map((l) => l.id), ['mombasa']);

      // Switching to a saved location keeps the other one, without duplicates.
      controller.setActiveLocation(mombasa);
      settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation, mombasa);
      expect(settings.savedLocations.map((l) => l.id), ['kisumu']);

      // Selecting a brand new city inserts the previous active at the front.
      controller.setActiveLocation(nakuru);
      settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation, nakuru);
      expect(settings.savedLocations.map((l) => l.id), ['mombasa', 'kisumu']);

      // Re-selecting the already-active location is a no-op for the list.
      controller.setActiveLocation(nakuru);
      settings = container.read(settingsControllerProvider);
      expect(settings.savedLocations.map((l) => l.id), ['mombasa', 'kisumu']);
    });

    test('device location is never stored in saved locations', () async {
      final container = await makeContainer();
      final controller = container.read(settingsControllerProvider.notifier);
      final device = SavedLocation(
        id: 'device-current',
        displayName: 'Nairobi',
        country: 'Kenya',
        latitude: -1.29,
        longitude: 36.82,
        timeZoneId: 'Africa/Nairobi',
        source: LocationSource.device,
      );
      final mombasa = _loc('mombasa', 'Mombasa');
      final kisumu = _loc('kisumu', 'Kisumu');

      controller.setActiveLocation(device);
      controller.setActiveLocation(mombasa);
      var settings = container.read(settingsControllerProvider);
      expect(settings.savedLocations, isEmpty);

      // Leaving a manual location for a fresh device fix keeps the manual one.
      controller.setActiveLocation(kisumu);
      controller.setActiveLocation(device);
      settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation, device);
      expect(settings.savedLocations.map((l) => l.id), ['kisumu', 'mombasa']);

      // And switching away from the device fix again never saves it.
      controller.setActiveLocation(_loc('nakuru', 'Nakuru'));
      settings = container.read(settingsControllerProvider);
      expect(settings.savedLocations.map((l) => l.id), ['kisumu', 'mombasa']);
    });

    test('saved locations are capped at kMaxSavedLocations', () async {
      final container = await makeContainer();
      final controller = container.read(settingsControllerProvider.notifier);
      for (var i = 0; i < 12; i++) {
        controller.setActiveLocation(_loc('city-$i', 'City $i'));
      }
      final settings = container.read(settingsControllerProvider);
      expect(settings.activeLocation.id, 'city-11');
      expect(settings.savedLocations, hasLength(8));
      expect(
        settings.savedLocations.map((l) => l.id),
        ['city-10', 'city-9', 'city-8', 'city-7', 'city-6', 'city-5', 'city-4', 'city-3'],
      );
    });

    test('removeSavedLocation only removes the matching entry', () async {
      final container = await makeContainer(
        initial: AppSettings(
          activeLocation: _loc('a', 'A'),
          savedLocations: [_loc('b', 'B'), _loc('c', 'C')],
        ),
      );
      final controller = container.read(settingsControllerProvider.notifier);
      controller.removeSavedLocation('b');
      expect(
        container.read(settingsControllerProvider).savedLocations.map((l) => l.id),
        ['c'],
      );
      controller.removeSavedLocation('does-not-exist');
      expect(
        container.read(settingsControllerProvider).savedLocations.map((l) => l.id),
        ['c'],
      );
    });

    test('mutations are immutable snapshots', () async {
      final container = await makeContainer();
      final before = container.read(settingsControllerProvider);
      container
          .read(settingsControllerProvider.notifier)
          .setShowSunrise(false);
      final after = container.read(settingsControllerProvider);
      expect(identical(before, after), isFalse);
      expect(before.showSunrise, isTrue);
      expect(after.showSunrise, isFalse);
    });
  });
}
