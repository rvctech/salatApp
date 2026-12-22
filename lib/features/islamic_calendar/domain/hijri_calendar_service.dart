import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';

/// English month names used for the Umm al-Qura calendar in this app.
const List<String> kHijriMonthNames = [
  'Muharram',
  'Safar',
  "Rabi' al-Awwal",
  "Rabi' al-Thani",
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhul-Qa'dah",
  'Dhul-Hijjah',
];

/// Arabic month names for display alongside English names.
const List<String> kHijriMonthNamesArabic = [
  'مُحَرَّم',
  'صَفَر',
  'رَبيع الأوَّل',
  'رَبيع الآخِر',
  'جُمادى الأولى',
  'جُمادى الآخِرة',
  'رَجَب',
  'شَعْبان',
  'رَمَضان',
  'شَوّال',
  'ذو القَعْدة',
  'ذو الحِجّة',
];

/// A date in the Hijri (Umm al-Qura) calendar.
@immutable
class HijriDate {
  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  String get monthName => kHijriMonthNames[(month - 1).clamp(0, 11)];

  String get monthNameArabic =>
      kHijriMonthNamesArabic[(month - 1).clamp(0, 11)];

  /// "13 Rajab 1448 AH"
  String get formatted => '$day $monthName $year AH';

  /// "13 Rajab 1448"
  String get formattedShort => '$day $monthName $year';

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => formatted;
}

/// An Islamic occasion tied to a Hijri month and day.
@immutable
class IslamicEventDefinition {
  const IslamicEventDefinition({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.hijriMonth,
    required this.hijriDay,
    required this.description,
    this.isPrimary = false,
  });

  final String id;
  final String title;
  final String arabicTitle;
  final int hijriMonth;
  final int hijriDay;
  final String description;

  /// Major occasions highlighted more prominently in the calendar.
  final bool isPrimary;
}

/// A concrete occurrence of an [IslamicEventDefinition] on a Gregorian date.
@immutable
class IslamicEventOccurrence {
  const IslamicEventOccurrence({
    required this.event,
    required this.gregorianDate,
    required this.hijriDate,
  });

  final IslamicEventDefinition event;
  final CalendarDate gregorianDate;
  final HijriDate hijriDate;
}

/// Key Islamic dates. Dates follow the Umm al-Qura calendar (with the user's
/// date adjustment applied) and are estimates, not a moon-sighting
/// declaration.
const List<IslamicEventDefinition> kIslamicEvents = [
  IslamicEventDefinition(
    id: 'islamic-new-year',
    title: 'Islamic New Year',
    arabicTitle: 'رأس السنة الهجرية',
    hijriMonth: 1,
    hijriDay: 1,
    description:
        'The first day of Muharram marks the beginning of the Hijri year.',
    isPrimary: true,
  ),
  IslamicEventDefinition(
    id: 'ashura',
    title: 'Day of Ashura',
    arabicTitle: 'يوم عاشوراء',
    hijriMonth: 1,
    hijriDay: 10,
    description:
        'A blessed day of fasting commemorating the deliverance of Musa '
        '(peace be upon him).',
  ),
  IslamicEventDefinition(
    id: 'mawlid',
    title: "Mawlid (12 Rabi' al-Awwal)",
    arabicTitle: 'المولد النبوي',
    hijriMonth: 3,
    hijriDay: 12,
    description:
        "Observed by many Muslims as the anniversary of the birth of the "
        "Prophet Muhammad (peace be upon him). Some communities mark it on "
        "other dates or do not observe it.",
  ),
  IslamicEventDefinition(
    id: 'isra-miraj',
    title: "Isra' and Mi'raj",
    arabicTitle: 'الإسراء والمعراج',
    hijriMonth: 7,
    hijriDay: 27,
    description:
        'Commemorates the night journey and ascension of the Prophet '
        'Muhammad (peace be upon him).',
  ),
  IslamicEventDefinition(
    id: 'mid-shaban',
    title: "Mid-Sha'ban",
    arabicTitle: 'ليلة النصف من شعبان',
    hijriMonth: 8,
    hijriDay: 15,
    description:
        "The 15th of Sha'ban. Observed by many with extra worship and "
        'fasting as Ramadan approaches.',
  ),
  IslamicEventDefinition(
    id: 'ramadan-begins',
    title: 'Ramadan begins',
    arabicTitle: 'بداية رمضان',
    hijriMonth: 9,
    hijriDay: 1,
    description:
        'The ninth month of the Hijri calendar, the month of fasting.',
    isPrimary: true,
  ),
  IslamicEventDefinition(
    id: 'laylat-al-qadr',
    title: 'Laylat al-Qadr (27 Ramadan)',
    arabicTitle: 'ليلة القدر',
    hijriMonth: 9,
    hijriDay: 27,
    description:
        'The Night of Decree, sought in the last ten nights of Ramadan. The '
        '27th is the most widely observed date.',
    isPrimary: true,
  ),
  IslamicEventDefinition(
    id: 'eid-al-fitr',
    title: 'Eid al-Fitr',
    arabicTitle: 'عيد الفطر',
    hijriMonth: 10,
    hijriDay: 1,
    description: 'The festival marking the end of Ramadan.',
    isPrimary: true,
  ),
  IslamicEventDefinition(
    id: 'arafah',
    title: 'Day of Arafah',
    arabicTitle: 'يوم عرفة',
    hijriMonth: 12,
    hijriDay: 9,
    description:
        'The day of standing at Arafah during Hajj. Fasting is recommended '
        'for those not performing Hajj.',
  ),
  IslamicEventDefinition(
    id: 'eid-al-adha',
    title: 'Eid al-Adha',
    arabicTitle: 'عيد الأضحى',
    hijriMonth: 12,
    hijriDay: 10,
    description:
        'The festival of sacrifice, marking the completion of Hajj.',
    isPrimary: true,
  ),
];

/// Converts between Gregorian dates and the app's Hijri calendar.
///
/// The Hijri date for a Gregorian day is the Umm al-Qura date of that day
/// shifted forward by [offsetDays]. A positive offset advances the displayed
/// Hijri date by that many days (and therefore moves Islamic dates such as
/// the start of Ramadan earlier on the Gregorian calendar).
class HijriCalendarService {
  const HijriCalendarService();

  /// The Hijri date for [date], or null if it lies outside the supported range
  /// of the Umm al-Qura dataset (1356–1500 AH / 1937–2077 CE).
  HijriDate? hijriFor(CalendarDate date, {int offsetDays = 0}) {
    final adjusted = date.addDays(offsetDays);
    try {
      final calendar = HijriCalendar.fromDate(
        DateTime(adjusted.year, adjusted.month, adjusted.day),
      );
      return HijriDate(
        year: calendar.hYear,
        month: calendar.hMonth,
        day: calendar.hDay,
      );
    } catch (_) {
      return null;
    }
  }

  /// Events falling on the Gregorian date [date] after applying [offsetDays].
  List<IslamicEventOccurrence> eventsOn(
    CalendarDate date, {
    int offsetDays = 0,
  }) {
    final hijri = hijriFor(date, offsetDays: offsetDays);
    if (hijri == null) return const [];
    return [
      for (final event in kIslamicEvents)
        if (event.hijriMonth == hijri.month && event.hijriDay == hijri.day)
          IslamicEventOccurrence(
            event: event,
            gregorianDate: date,
            hijriDate: hijri,
          ),
    ];
  }

  /// All event occurrences in a Gregorian month (ordered by date).
  List<IslamicEventOccurrence> eventsInMonth(
    int year,
    int month, {
    int offsetDays = 0,
  }) {
    final days = DateTime(year, month + 1, 0).day;
    final result = <IslamicEventOccurrence>[];
    for (var day = 1; day <= days; day++) {
      result.addAll(
        eventsOn(CalendarDate(year, month, day), offsetDays: offsetDays),
      );
    }
    return result;
  }

  /// Upcoming occurrences on or after [from], scanning [days] ahead.
  List<IslamicEventOccurrence> upcomingEvents(
    CalendarDate from, {
    int offsetDays = 0,
    int days = 400,
    int limit = 6,
  }) {
    final result = <IslamicEventOccurrence>[];
    for (var i = 0; i < days && result.length < limit; i++) {
      result.addAll(eventsOn(from.addDays(i), offsetDays: offsetDays));
    }
    return result.sublist(0, result.length.clamp(0, limit));
  }

  /// "Rajab – Sha'ban 1448 AH" (or a single month when the Gregorian month
  /// falls inside one Hijri month).
  String monthRangeLabel(int year, int month, {int offsetDays = 0}) {
    final first = hijriFor(CalendarDate(year, month, 1), offsetDays: offsetDays);
    final lastDay = DateTime(year, month + 1, 0).day;
    final last = hijriFor(
      CalendarDate(year, month, lastDay),
      offsetDays: offsetDays,
    );
    if (first == null || last == null) return 'Hijri date unavailable';
    if (first.year == last.year && first.month == last.month) {
      return '${first.monthName} ${first.year} AH';
    }
    if (first.year == last.year) {
      return '${first.monthName} – ${last.monthName} ${first.year} AH';
    }
    return '${first.monthName} ${first.year} – ${last.monthName} '
        '${last.year} AH';
  }

  /// Convenience: the Hijri date formatted for display, e.g. "13 Rajab 1448 AH".
  String formatHijri(CalendarDate date, {int offsetDays = 0}) {
    final hijri = hijriFor(date, offsetDays: offsetDays);
    return hijri?.formatted ?? 'Hijri date unavailable';
  }
}

/// Weekday helper used by the calendar screen. [weekStart] is a
/// [DateTime] weekday constant (Monday = 1 ... Sunday = 7).
List<int> weekdaysForGrid(int weekStart) {
  return List.generate(7, (index) => ((weekStart - 1 + index) % 7) + 1);
}

/// Short weekday labels in grid order.
List<String> weekdayLabelsForGrid(int weekStart) {
  final labels = weekdaysForGrid(weekStart).map(weekdayShortName).toList();
  return labels;
}
