import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/l10n/app_language.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/features/worship/domain/tracker.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => setCurrentAppLanguage(AppLanguage.english));

  group('AppLanguage', () {
    test('supports English and Arabic with correct direction', () {
      expect(AppLanguage.values.map((l) => l.code), ['en', 'ar']);
      expect(AppLanguage.english.nativeName, 'English');
      expect(AppLanguage.english.englishName, 'English');
      expect(AppLanguage.english.isRtl, isFalse);
      expect(AppLanguage.english.isArabic, isFalse);
      expect(AppLanguage.arabic.nativeName, 'العربية');
      expect(AppLanguage.arabic.englishName, 'Arabic');
      expect(AppLanguage.arabic.isRtl, isTrue);
      expect(AppLanguage.arabic.isArabic, isTrue);
    });

    test('fromCode resolves ar, en and falls back to English', () {
      expect(AppLanguage.fromCode('ar'), AppLanguage.arabic);
      expect(AppLanguage.fromCode('en'), AppLanguage.english);
      expect(AppLanguage.fromCode('fr'), AppLanguage.english);
      expect(AppLanguage.fromCode(null), AppLanguage.english);
      expect(AppLanguage.fromCode(''), AppLanguage.english);
      expect(AppLanguage.isSupported('en'), isTrue);
      expect(AppLanguage.isSupported('ar'), isTrue);
      expect(AppLanguage.isSupported('fr'), isFalse);
      expect(AppLanguage.isSupported(null), isFalse);
    });
  });

  group('translateText', () {
    test('English is returned unchanged', () {
      expect(translateText('Settings', AppLanguage.english), 'Settings');
      expect(translateText('Fajr 5:10 AM', AppLanguage.english), 'Fajr 5:10 AM');
      expect(translateText('', AppLanguage.english), '');
    });

    test('Arabic uses exact catalogue entries for UI labels', () {
      expect(translateText('Settings', AppLanguage.arabic), 'الإعدادات');
      expect(translateText('Home', AppLanguage.arabic), 'الرئيسية');
      expect(translateText('Qibla', AppLanguage.arabic), 'القبلة');
      expect(translateText('Worship', AppLanguage.arabic), 'العبادة');
      expect(translateText('Fonts', AppLanguage.arabic), 'الخطوط');
      expect(translateText('Themes', AppLanguage.arabic), 'السمات');
      expect(translateText('Interface language', AppLanguage.arabic), 'لغة الواجهة');
      expect(translateText('Fajr', AppLanguage.arabic), 'الفجر');
      expect(translateText('Dhuhr', AppLanguage.arabic), 'الظهر');
      expect(translateText('Alert sound', AppLanguage.arabic), 'نغمة التنبيه');
      expect(translateText('Short adhan', AppLanguage.arabic), 'أذان قصير');
      expect(translateText('Back', AppLanguage.arabic), 'رجوع');
      expect(translateText('AFTER PRAYER', AppLanguage.arabic), 'بعد الصلاة');
    });

    test('templates fill runtime values and translate the values too', () {
      // Common launch cities have exact entries; other cities flow through the
      // template and keep the proper noun in Latin.
      expect(
        translateText('Location set to Nairobi, Kenya', AppLanguage.arabic),
        'تم تعيين الموقع إلى نيروبي، كينيا',
      );
      expect(
        translateText('Location set to Paris, France', AppLanguage.arabic),
        'تم تعيين الموقع إلى Paris, France',
      );
      expect(
        translateText('You are viewing Paris, France as the default location. Tap the location above to choose your own city — or use your device location.', AppLanguage.arabic),
        'أنت تعرض Paris, France كالموقع الافتراضي. اضغط على الموقع أعلاه لاختيار مدينتك — أو استخدم موقع جهازك.',
      );
      expect(
        translateText('You are viewing Nairobi, Kenya as the default location. Tap the location above to choose your own city — or use your device location.', AppLanguage.arabic),
        'تعرض الآن نيروبي، كينيا كموقع افتراضي. اضغط على الموقع أعلاه لاختيار مدينتك — أو استخدم موقع جهازك.',
      );
      expect(
        translateText('until Dhuhr', AppLanguage.arabic),
        'حتى الظهر',
      );
      expect(
        translateText('In 14 days', AppLanguage.arabic),
        'خلال 14 يومًا',
      );
      expect(
        translateText('3/5 today · 2-day streak', AppLanguage.arabic),
        '3/5 اليوم · تسلسل 2 أيام',
      );
      expect(
        translateText('5/5 today · 1-day streak', AppLanguage.arabic),
        '5/5 اليوم · تسلسل يوم واحد',
      );
      expect(
        translateText('SubhanAllah · target 33', AppLanguage.arabic),
        'سبحان الله · الهدف 33',
      );
      expect(
        translateText('target 33 · +1 extra', AppLanguage.arabic),
        'الهدف 33 · +1 إضافي',
      );
      expect(
        translateText('Target reached — may it be accepted. +1 beyond target.', AppLanguage.arabic),
        'تحقق الهدف — تقبّل الله. +1 فوق الهدف.',
      );
      expect(
        translateText('15 duas', AppLanguage.arabic),
        '15 دعاء',
      );
      expect(
        translateText('NAME OF THE DAY · 59/99', AppLanguage.arabic),
        'اسم اليوم · 59/99',
      );
      expect(
        translateText('Turn 93° left', AppLanguage.arabic),
        'استدر 93° يسارًا',
      );
      expect(
        translateText('Facing the Qibla', AppLanguage.arabic),
        'أنت تواجه القبلة',
      );
      expect(
        translateText('Preview Ping', AppLanguage.arabic),
        'معاينة نغمة قصيرة',
      );
      expect(
        translateText('Remove London', AppLanguage.arabic),
        'إزالة London',
      );
    });

    test('token replacement handles dates, clocks, compass letters and units', () {
      expect(
        translateText('Tuesday, 22 December 2026', AppLanguage.arabic),
        'الثلاثاء، 22 ديسمبر 2026',
      );
      expect(
        translateText('13 Rajab 1448 AH', AppLanguage.arabic),
        '13 رجب 1448 هـ',
      );
      expect(
        translateText('Fajr 5:10 AM', AppLanguage.arabic),
        'الفجر 5:10 ص',
      );
      expect(
        translateText('Dhuhr 12:31 PM', AppLanguage.arabic),
        'الظهر 12:31 م',
      );
      expect(
        translateText('Fajr 5:12', AppLanguage.arabic),
        'الفجر 5:12',
      );
      expect(
        translateText('2,547 km', AppLanguage.arabic),
        '2,547 كم',
      );
      expect(
        translateText('100° E', AppLanguage.arabic),
        '100° ق',
      );
      expect(
        translateText('50° NE', AppLanguage.arabic),
        '50° ش ق',
      );
      expect(
        translateText('almost due north', AppLanguage.arabic),
        'شمالًا تمامًا تقريبًا',
      );
      expect(
        translateText('Sahih Muslim', AppLanguage.arabic),
        'صحيح مسلم',
      );
    });

    test('unknown strings fall back to English and can be collected', () {
      final seen = <String>[];
      final previous = untranslatedCollector;
      untranslatedCollector = seen.add;
      addTearDown(() => untranslatedCollector = previous);

      expect(translateText('Some brand new label', AppLanguage.arabic), 'Some brand new label');
      expect(seen, ['Some brand new label']);

      seen.clear();
      expect(translateText('Settings', AppLanguage.english), 'Settings');
      expect(seen, ['Settings']);
    });
  });

  group('Settings integration', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('AppSettings defaults to English, validates and round-trips', () {
      const defaults = AppSettings();
      expect(defaults.languageCode, 'en');
      expect(defaults.language, AppLanguage.english);

      const arabic = AppSettings(languageCode: 'ar');
      expect(arabic.language, AppLanguage.arabic);
      final decoded = jsonDecode(jsonEncode(arabic.toJson())) as Map<String, dynamic>;
      expect(AppSettings.fromJson(decoded).languageCode, 'ar');

      // Unsupported stored values fall back to English.
      final unknown = AppSettings.fromJson({'languageCode': 'fr'});
      expect(unknown.languageCode, 'en');
      final wrongType = AppSettings.fromJson({'languageCode': 7});
      expect(wrongType.languageCode, 'en');

      // copyWith validates too and keeps the current value when omitted.
      expect(arabic.copyWith(languageCode: 'fr').languageCode, 'en');
      expect(arabic.copyWith().languageCode, 'ar');
      expect(const AppSettings().copyWith(languageCode: 'ar').language, AppLanguage.arabic);
    });

    test('SettingsController.setLanguage persists the choice immediately', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsControllerProvider.notifier);
      expect(container.read(settingsControllerProvider).languageCode, 'en');

      controller.setLanguage(AppLanguage.arabic);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(settingsControllerProvider).languageCode, 'ar');
      var reloaded = SettingsRepository(prefs).load();
      expect(reloaded.languageCode, 'ar');
      expect(reloaded.language, AppLanguage.arabic);

      controller.setLanguage(AppLanguage.english);
      await Future<void>.delayed(Duration.zero);
      reloaded = SettingsRepository(prefs).load();
      expect(reloaded.languageCode, 'en');
    });

    test('language is independent from theme, fonts and time format', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsControllerProvider.notifier);
      controller.setLanguage(AppLanguage.arabic);
      controller.setFont('poppins');
      controller.setThemePreference(AppThemePreference.light);
      controller.setTimeFormat(TimeFormatPreference.twentyFourHour);
      await Future<void>.delayed(Duration.zero);
      final settings = container.read(settingsControllerProvider);
      expect(settings.language, AppLanguage.arabic);
      expect(settings.fontPair.summary, 'Poppins');
      expect(settings.themePreference, AppThemePreference.light);
      expect(settings.use24Hour, isTrue);
    });
  });

  group('Global language helpers', () {
    test('currentAppLanguage updates through setCurrentAppLanguage', () {
      expect(currentAppLanguage, AppLanguage.english);
      setCurrentAppLanguage(AppLanguage.arabic);
      expect(currentAppLanguage, AppLanguage.arabic);
      setCurrentAppLanguage(AppLanguage.english);
      expect(currentAppLanguage, AppLanguage.english);
    });

    test('Arabic changes the prayer-tracker weekday initials', () {
      final day = const TrackerDay(
        date: CalendarDate(2026, 12, 22),
        doneCount: 0,
        isToday: true,
      );
      expect(day.weekdayInitial, 'T'); // Tuesday in English
      setCurrentAppLanguage(AppLanguage.arabic);
      expect(day.weekdayInitial, 'ث');
    });

    test('prayer Arabic names stay available alongside translations', () {
      setCurrentAppLanguage(AppLanguage.arabic);
      expect(translateText(Prayer.fajr.displayName, AppLanguage.arabic), 'الفجر');
      expect(Prayer.dhuhr.arabicName, 'الظهر');
    });
  });
}
