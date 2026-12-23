import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/typography/app_fonts.dart';
import '../../../shared/models/saved_location.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';

/// Theme choice exposed in Settings → Themes.
///
/// The nine named themes mirror the Salat reference site's colour themes
/// (Teal Night is its "default" theme). [system] follows the device: Teal
/// Night in dark mode, Light in light mode.
enum AppThemePreference {
  system(
    'System',
    'Follows your device — Teal Night in dark mode, Light in light mode.',
    isLight: false,
  ),
  tealNight(
    'Teal Night',
    'Deep teal night with warm gold accents — the Salat signature.',
    isLight: false,
  ),
  light(
    'Light',
    'Warm paper white with royal blue highlights and golden amber.',
    isLight: true,
  ),
  midnight(
    'Midnight Blue',
    'Deep indigo night with sky-blue highlights and gold.',
    isLight: false,
  ),
  desert(
    'Desert Sand',
    'Golden sand tones with warm amber highlights.',
    isLight: true,
  ),
  purple(
    'Royal Purple',
    'Rich plum night with violet highlights and soft gold.',
    isLight: false,
  ),
  emerald(
    'Emerald Dawn',
    'Fresh emerald night with mint highlights and warm gold.',
    isLight: false,
  ),
  ocean(
    'Ocean Blue',
    'Deep sea night with bright cyan highlights and gold.',
    isLight: false,
  ),
  rose(
    'Rose Gold',
    'Soft plum night with rose and peach-gold accents.',
    isLight: false,
  ),
  frost(
    'Frost',
    'Icy pale blue with crisp sky-blue highlights.',
    isLight: true,
  );

  const AppThemePreference(this.label, this.description, {required this.isLight});

  final String label;

  /// Short description shown on the theme card.
  final String description;

  /// True for the light-background themes (Light, Desert Sand, Frost).
  final bool isLight;

  bool get isSystem => this == AppThemePreference.system;

  /// The concrete theme used when this preference is resolved for a device
  /// in [Brightness.dark] / [Brightness.light] mode. Named themes resolve to
  /// themselves; [system] resolves to Teal Night or Light.
  AppThemePreference resolve({required bool systemIsDark}) {
    if (!isSystem) return this;
    return systemIsDark
        ? AppThemePreference.tealNight
        : AppThemePreference.light;
  }
}

/// Clock format preference.
enum TimeFormatPreference {
  twelveHour('12-hour'),
  twentyFourHour('24-hour');

  const TimeFormatPreference(this.label);
  final String label;
}

/// First day of the week used by the calendar grid.
enum WeekStartPreference {
  monday(DateTime.monday, 'Monday'),
  sunday(DateTime.sunday, 'Sunday'),
  saturday(DateTime.saturday, 'Saturday');

  const WeekStartPreference(this.weekday, this.label);

  /// [DateTime] weekday constant (Monday = 1 ... Sunday = 7).
  final int weekday;
  final String label;
}

/// How a prayer reminder is delivered.
enum ReminderStyle {
  sound('sound', 'Sound', 'Plays a notification sound and vibrates.'),
  vibrate('vibrate', 'Vibrate', 'Vibrates without a sound.'),
  silent('silent', 'Silent', 'Shows a quiet notification without sound or vibration.');

  const ReminderStyle(this.id, this.label, this.description);
  final String id;
  final String label;
  final String description;

  static ReminderStyle fromId(String? id) => ReminderStyle.values.firstWhere(
    (style) => style.id == id,
    orElse: () => ReminderStyle.sound,
  );
}

/// Sound played when a prayer reminder with the "Sound" style fires (and when
/// previewing the choice in Settings).
enum AlertSound {
  ping(
    'ping',
    'Ping',
    'A gentle two-note chime (A5 → D6).',
  ),
  adhanShort(
    'adhanShort',
    'Short adhan',
    '“Allahu akbar, Allahu akbar” — the opening takbir only.',
  ),
  adhanFull(
    'adhanFull',
    'Full adhan',
    'The complete call to prayer in the chosen adhan voice.',
  );

  const AlertSound(this.id, this.label, this.description);

  /// Stable identifier persisted in settings.
  final String id;
  final String label;
  final String description;

  static AlertSound fromId(String? id) => AlertSound.values.firstWhere(
    (sound) => sound.id == id,
    orElse: () => AlertSound.ping,
  );
}

/// Per-prayer reminder configuration.
@immutable
class PrayerReminder {
  const PrayerReminder({
    this.enabled = true,
    this.minutesBefore = 0,
    this.style = ReminderStyle.sound,
  });

  static const int minMinutesBefore = 0;
  static const int maxMinutesBefore = 120;

  final bool enabled;

  /// `0` means at prayer time; positive values remind that many minutes
  /// before the prayer begins.
  final int minutesBefore;
  final ReminderStyle style;

  bool get isAtPrayerTime => minutesBefore <= 0;

  PrayerReminder copyWith({
    bool? enabled,
    int? minutesBefore,
    ReminderStyle? style,
  }) {
    return PrayerReminder(
      enabled: enabled ?? this.enabled,
      minutesBefore: (minutesBefore ?? this.minutesBefore).clamp(
        minMinutesBefore,
        maxMinutesBefore,
      ),
      style: style ?? this.style,
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'minutesBefore': minutesBefore,
    'style': style.id,
  };

  factory PrayerReminder.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PrayerReminder();
    final minutes = json['minutesBefore'];
    return PrayerReminder(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      minutesBefore: minutes is num
          ? minutes.round().clamp(minMinutesBefore, maxMinutesBefore)
          : 0,
      style: ReminderStyle.fromId(json['style'] as String?),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerReminder &&
      other.enabled == enabled &&
      other.minutesBefore == minutesBefore &&
      other.style == style;

  @override
  int get hashCode => Object.hash(enabled, minutesBefore, style);
}

/// The single source of truth for user preferences.
@immutable
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.displayFontId = kDefaultDisplayFontId,
    this.bodyFontId = kDefaultBodyFontId,
    this.timeFormat = TimeFormatPreference.twelveHour,
    this.weekStart = WeekStartPreference.monday,
    this.showSunrise = true,
    this.hijriOffset = 0,
    this.calculation = const PrayerCalculationConfig(),
    this.notificationsEnabled = false,
    this.alertSound = AlertSound.ping,
    this.adhanVoice = AdhanVoice.classic,
    this.reminders = const {},
    this.onboardingComplete = false,
    this.activeLocation = SavedLocation.nairobiDefault,
    this.savedLocations = const [],
    this.languageCode = 'en',
  });

  final AppThemePreference themePreference;

  /// Bundled font id used for headings, times and numerals.
  final String displayFontId;

  /// Bundled font id used for body text and labels.
  final String bodyFontId;

  final TimeFormatPreference timeFormat;
  final WeekStartPreference weekStart;
  final bool showSunrise;
  final int hijriOffset;
  final PrayerCalculationConfig calculation;
  final bool notificationsEnabled;

  /// Sound used for reminders whose style is [ReminderStyle.sound].
  final AlertSound alertSound;

  /// Reciter/recording used when [alertSound] is an adhan (short or full).
  final AdhanVoice adhanVoice;

  /// Per-prayer reminders. Any prayer missing from the map uses
  /// [defaultReminderFor].
  final Map<Prayer, PrayerReminder> reminders;
  final bool onboardingComplete;
  final SavedLocation activeLocation;

  /// Additional locations the user can switch to quickly (the active location
  /// is stored separately and is never repeated here).
  final List<SavedLocation> savedLocations;

  /// Interface language: `en` (English) or `ar` (Arabic, right-to-left).
  final String languageCode;

  /// The resolved interface language.
  AppLanguage get language => AppLanguage.fromCode(languageCode);

  static const PrayerReminder defaultReminder = PrayerReminder();

  bool get use24Hour => timeFormat == TimeFormatPreference.twentyFourHour;

  /// The validated display/body font pair chosen by the user.
  AppFontPair get fontPair => AppFontPair.validated(displayFontId, bodyFontId);

  /// True when at least one prayer has reminders enabled and reminders are
  /// switched on globally.
  bool get hasEnabledReminders =>
      notificationsEnabled && enabledReminderCount > 0;

  PrayerReminder reminderFor(Prayer prayer) =>
      reminders[prayer] ?? defaultReminder;

  int get enabledReminderCount => Prayer.salahPrayers
      .where((prayer) => reminderFor(prayer).enabled)
      .length;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    String? displayFontId,
    String? bodyFontId,
    TimeFormatPreference? timeFormat,
    WeekStartPreference? weekStart,
    bool? showSunrise,
    int? hijriOffset,
    PrayerCalculationConfig? calculation,
    bool? notificationsEnabled,
    AlertSound? alertSound,
    AdhanVoice? adhanVoice,
    Map<Prayer, PrayerReminder>? reminders,
    bool? onboardingComplete,
    SavedLocation? activeLocation,
    List<SavedLocation>? savedLocations,
    String? languageCode,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      displayFontId: displayFontId == null
          ? this.displayFontId
          : (isKnownFontId(displayFontId)
                ? displayFontId
                : kDefaultDisplayFontId),
      bodyFontId: bodyFontId == null
          ? this.bodyFontId
          : (isKnownFontId(bodyFontId) ? bodyFontId : kDefaultBodyFontId),
      timeFormat: timeFormat ?? this.timeFormat,
      weekStart: weekStart ?? this.weekStart,
      showSunrise: showSunrise ?? this.showSunrise,
      hijriOffset: (hijriOffset ?? this.hijriOffset).clamp(
        kMinHijriOffset,
        kMaxHijriOffset,
      ),
      calculation: calculation ?? this.calculation,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      alertSound: alertSound ?? this.alertSound,
      adhanVoice: adhanVoice ?? this.adhanVoice,
      reminders: reminders ?? this.reminders,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      activeLocation: activeLocation ?? this.activeLocation,
      savedLocations: savedLocations ?? this.savedLocations,
      languageCode: languageCode == null
          ? this.languageCode
          : (AppLanguage.isSupported(languageCode) ? languageCode : 'en'),
    );
  }

  AppSettings withReminder(Prayer prayer, PrayerReminder reminder) {
    return copyWith(reminders: {...reminders, prayer: reminder});
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'themePreference': themePreference.name,
    'displayFontId': displayFontId,
    'bodyFontId': bodyFontId,
    'timeFormat': timeFormat.name,
    'weekStart': weekStart.name,
    'showSunrise': showSunrise,
    'hijriOffset': hijriOffset,
    'calculation': {
      'methodId': calculation.methodId,
      'asrMethod': calculation.asrMethod.name,
      'highLatitudeRule': calculation.highLatitudeRule.name,
      'adjustments': calculation.adjustments.toJson(),
    },
    'notificationsEnabled': notificationsEnabled,
    'alertSound': alertSound.id,
    'adhanVoice': adhanVoice.id,
    'reminders': {
      for (final entry in reminders.entries) entry.key.key: entry.value.toJson(),
    },
    'onboardingComplete': onboardingComplete,
    'activeLocation': activeLocation.toJson(),
    'savedLocations': [for (final location in savedLocations) location.toJson()],
    'languageCode': languageCode,
  };

  static T _enumByName<T extends Enum>(
    List<T> values,
    Object? name,
    T fallback,
  ) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }

  /// Rebuilds settings from stored JSON. Unknown or malformed fields fall
  /// back to defaults so a corrupt preference never bricks the app.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();

    final calculationJson = json['calculation'];
    var calculation = defaults.calculation;
    if (calculationJson is Map) {
      final map = calculationJson.cast<String, dynamic>();
      final adjustmentsJson = map['adjustments'];
      calculation = PrayerCalculationConfig(
        methodId: map['methodId'] is String
            ? map['methodId'] as String
            : defaults.calculation.methodId,
        asrMethod: _enumByName(
          AsrMethod.values,
          map['asrMethod'],
          defaults.calculation.asrMethod,
        ),
        highLatitudeRule: _enumByName(
          HighLatitudeRuleOption.values,
          map['highLatitudeRule'],
          defaults.calculation.highLatitudeRule,
        ),
        adjustments: adjustmentsJson is Map
            ? PrayerAdjustments.fromJson(adjustmentsJson.cast<String, dynamic>())
            : const PrayerAdjustments(),
      );
    }

    final reminders = <Prayer, PrayerReminder>{};
    final remindersJson = json['reminders'];
    if (remindersJson is Map) {
      for (final entry in remindersJson.entries) {
        final prayer = Prayer.salahPrayers
            .where((candidate) => candidate.key == entry.key)
            .firstOrNull;
        if (prayer != null && entry.value is Map) {
          reminders[prayer] = PrayerReminder.fromJson(
            (entry.value as Map).cast<String, dynamic>(),
          );
        }
      }
    }

    SavedLocation activeLocation = defaults.activeLocation;
    final locationJson = json['activeLocation'];
    if (locationJson is Map) {
      try {
        activeLocation = SavedLocation.fromJson(
          locationJson.cast<String, dynamic>(),
        );
      } catch (_) {
        activeLocation = defaults.activeLocation;
      }
    }

    final savedLocations = <SavedLocation>[];
    final savedJson = json['savedLocations'];
    if (savedJson is List) {
      for (final item in savedJson) {
        if (item is Map) {
          try {
            final location = SavedLocation.fromJson(item.cast<String, dynamic>());
            if (location.id != activeLocation.id) savedLocations.add(location);
          } catch (_) {
            // Skip malformed entries.
          }
        }
      }
    }

    final offsetValue = json['hijriOffset'];
    final displayFontValue = json['displayFontId'];
    final bodyFontValue = json['bodyFontId'];
    // Older builds stored `dark`; it maps to the Teal Night theme.
    final rawTheme = json['themePreference'];
    final themePreference = rawTheme == 'dark'
        ? AppThemePreference.tealNight
        : _enumByName(
            AppThemePreference.values,
            rawTheme,
            defaults.themePreference,
          );
    return AppSettings(
      themePreference: themePreference,
      displayFontId: displayFontValue is String && isKnownFontId(displayFontValue)
          ? displayFontValue
          : defaults.displayFontId,
      bodyFontId: bodyFontValue is String && isKnownFontId(bodyFontValue)
          ? bodyFontValue
          : defaults.bodyFontId,
      timeFormat: _enumByName(
        TimeFormatPreference.values,
        json['timeFormat'],
        defaults.timeFormat,
      ),
      weekStart: _enumByName(
        WeekStartPreference.values,
        json['weekStart'],
        defaults.weekStart,
      ),
      showSunrise: json['showSunrise'] is bool
          ? json['showSunrise'] as bool
          : defaults.showSunrise,
      hijriOffset: offsetValue is num
          ? offsetValue.round().clamp(kMinHijriOffset, kMaxHijriOffset)
          : defaults.hijriOffset,
      calculation: calculation,
      notificationsEnabled: json['notificationsEnabled'] is bool
          ? json['notificationsEnabled'] as bool
          : defaults.notificationsEnabled,
      alertSound: AlertSound.fromId(
        json['alertSound'] is String ? json['alertSound'] as String : null,
      ),
      adhanVoice: AdhanVoice.fromId(
        json['adhanVoice'] is String ? json['adhanVoice'] as String : null,
      ),
      reminders: reminders,
      onboardingComplete: json['onboardingComplete'] is bool
          ? json['onboardingComplete'] as bool
          : defaults.onboardingComplete,
      activeLocation: activeLocation,
      savedLocations: List.unmodifiable(savedLocations),
      languageCode:
          json['languageCode'] is String &&
              AppLanguage.isSupported(json['languageCode'] as String)
          ? json['languageCode'] as String
          : defaults.languageCode,
    );
  }
}
