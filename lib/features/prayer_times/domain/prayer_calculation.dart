import 'package:flutter/foundation.dart';
import 'package:prayer_time_plus/prayer_time_plus.dart' as ptp;

import 'prayer.dart';

/// Juristic method used for Asr.
enum AsrMethod {
  /// Standard (Shafi'i, Maliki, Hanbali): shadow = object + its noon shadow.
  standard('Standard (Shafi\'i, Maliki, Hanbali)'),
  hanafi('Hanafi');

  const AsrMethod(this.label);
  final String label;
}

/// Rule used when twilight does not occur at high latitudes.
enum HighLatitudeRuleOption {
  automatic(
    'Automatic (recommended)',
    'Uses the normal angle-based times, falling back to one-seventh of the '
        'night when Fajr or Isha would be undefined.',
  ),
  middleOfTheNight(
    'Middle of the night',
    'Fajr and Isha are kept no further than half the night from Sunrise and '
        'Maghrib.',
  ),
  seventhOfTheNight(
    'One-seventh of the night',
    'Fajr and Isha are kept no further than one-seventh of the night from '
        'Sunrise and Maghrib.',
  ),
  twilightAngle(
    'Angle-based (twilight angle)',
    'The night portion is proportional to the twilight angle (angle ÷ 60).',
  ),
  none(
    'None',
    'No high-latitude adjustment. Times that cannot be calculated are shown '
        'as unavailable.',
  );

  const HighLatitudeRuleOption(this.label, this.description);
  final String label;
  final String description;

  ptp.HighLatitudeRule get preset => switch (this) {
    HighLatitudeRuleOption.automatic => ptp.HighLatitudeRule.automatic,
    HighLatitudeRuleOption.middleOfTheNight =>
      ptp.HighLatitudeRule.middleOfTheNight,
    HighLatitudeRuleOption.seventhOfTheNight =>
      ptp.HighLatitudeRule.seventhOfTheNight,
    HighLatitudeRuleOption.twilightAngle => ptp.HighLatitudeRule.twilightAngle,
    HighLatitudeRuleOption.none => ptp.HighLatitudeRule.none,
  };
}

/// Per-prayer minute adjustments. Positive delays, negative advances.
@immutable
class PrayerAdjustments {
  const PrayerAdjustments({
    this.fajr = 0,
    this.sunrise = 0,
    this.dhuhr = 0,
    this.asr = 0,
    this.maghrib = 0,
    this.isha = 0,
  });

  static const int minMinutes = -30;
  static const int maxMinutes = 30;

  final int fajr;
  final int sunrise;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;

  int forPrayer(Prayer prayer) => switch (prayer) {
    Prayer.fajr => fajr,
    Prayer.sunrise => sunrise,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
  };

  bool get isModified =>
      fajr != 0 ||
      sunrise != 0 ||
      dhuhr != 0 ||
      asr != 0 ||
      maghrib != 0 ||
      isha != 0;

  PrayerAdjustments withAdjustment(Prayer prayer, int minutes) {
    final clamped = minutes.clamp(minMinutes, maxMinutes);
    return switch (prayer) {
      Prayer.fajr => copyWith(fajr: clamped),
      Prayer.sunrise => copyWith(sunrise: clamped),
      Prayer.dhuhr => copyWith(dhuhr: clamped),
      Prayer.asr => copyWith(asr: clamped),
      Prayer.maghrib => copyWith(maghrib: clamped),
      Prayer.isha => copyWith(isha: clamped),
    };
  }

  PrayerAdjustments copyWith({
    int? fajr,
    int? sunrise,
    int? dhuhr,
    int? asr,
    int? maghrib,
    int? isha,
  }) {
    return PrayerAdjustments(
      fajr: fajr ?? this.fajr,
      sunrise: sunrise ?? this.sunrise,
      dhuhr: dhuhr ?? this.dhuhr,
      asr: asr ?? this.asr,
      maghrib: maghrib ?? this.maghrib,
      isha: isha ?? this.isha,
    );
  }

  /// Stable compact form used in cache keys: `f,sr,d,a,m,i`.
  String get cacheToken => '$fajr,$sunrise,$dhuhr,$asr,$maghrib,$isha';

  Map<String, dynamic> toJson() => {
    'fajr': fajr,
    'sunrise': sunrise,
    'dhuhr': dhuhr,
    'asr': asr,
    'maghrib': maghrib,
    'isha': isha,
  };

  factory PrayerAdjustments.fromJson(Map<String, dynamic>? json) {
    int read(String key) {
      final value = json?[key];
      if (value is num) return value.round().clamp(minMinutes, maxMinutes);
      return 0;
    }

    return PrayerAdjustments(
      fajr: read('fajr'),
      sunrise: read('sunrise'),
      dhuhr: read('dhuhr'),
      asr: read('asr'),
      maghrib: read('maghrib'),
      isha: read('isha'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerAdjustments &&
      other.fajr == fajr &&
      other.sunrise == sunrise &&
      other.dhuhr == dhuhr &&
      other.asr == asr &&
      other.maghrib == maghrib &&
      other.isha == isha;

  @override
  int get hashCode => Object.hash(fajr, sunrise, dhuhr, asr, maghrib, isha);
}

/// The calculation inputs that affect prayer times.
///
/// Every one of these is part of the cache key, so changing any setting
/// always produces freshly calculated times.
@immutable
class PrayerCalculationConfig {
  const PrayerCalculationConfig({
    this.methodId = 'mwl',
    this.asrMethod = AsrMethod.standard,
    this.highLatitudeRule = HighLatitudeRuleOption.automatic,
    this.adjustments = const PrayerAdjustments(),
  });

  final String methodId;
  final AsrMethod asrMethod;
  final HighLatitudeRuleOption highLatitudeRule;
  final PrayerAdjustments adjustments;

  PrayerCalculationConfig copyWith({
    String? methodId,
    AsrMethod? asrMethod,
    HighLatitudeRuleOption? highLatitudeRule,
    PrayerAdjustments? adjustments,
  }) {
    return PrayerCalculationConfig(
      methodId: methodId ?? this.methodId,
      asrMethod: asrMethod ?? this.asrMethod,
      highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
      adjustments: adjustments ?? this.adjustments,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerCalculationConfig &&
      other.methodId == methodId &&
      other.asrMethod == asrMethod &&
      other.highLatitudeRule == highLatitudeRule &&
      other.adjustments == adjustments;

  @override
  int get hashCode =>
      Object.hash(methodId, asrMethod, highLatitudeRule, adjustments);
}
