/// The five daily prayers plus Sunrise.
///
/// Sunrise (Shuruq) is included in the timetable for context — it marks the
/// end of the Fajr window — but it is **not** a salah and is never counted as
/// the "next prayer".
enum Prayer {
  fajr('fajr', 'Fajr', 'الفجر', 'Dawn prayer', true),
  sunrise('sunrise', 'Sunrise', 'الشروق', 'Shuruq — not a prayer', false),
  dhuhr('dhuhr', 'Dhuhr', 'الظهر', 'Midday prayer', true),
  asr('asr', 'Asr', 'العصر', 'Afternoon prayer', true),
  maghrib('maghrib', 'Maghrib', 'المغرب', 'Sunset prayer', true),
  isha('isha', 'Isha', 'العشاء', 'Night prayer', true);

  const Prayer(
    this.key,
    this.displayName,
    this.arabicName,
    this.description,
    this.isSalah,
  );

  /// Stable lowercase identifier used in storage and notifications.
  final String key;
  final String displayName;
  final String arabicName;
  final String description;

  /// True for the five obligatory daily prayers; false for Sunrise.
  final bool isSalah;

  static Prayer fromKey(String key) => Prayer.values.firstWhere(
    (prayer) => prayer.key == key,
    orElse: () => Prayer.fajr,
  );

  /// The five prayers that count for reminders and the "next prayer".
  static const List<Prayer> salahPrayers = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  /// Order shown in the daily timetable.
  static const List<Prayer> timetableOrder = [
    Prayer.fajr,
    Prayer.sunrise,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];
}
