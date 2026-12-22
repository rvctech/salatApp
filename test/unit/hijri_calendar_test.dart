import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/islamic_calendar/domain/hijri_calendar_service.dart';

void main() {
  const service = HijriCalendarService();

  CalendarDate d(int year, int month, int day) => CalendarDate(year, month, day);

  group('HijriCalendarService.hijriFor', () {
    test('known Umm al-Qura reference dates', () {
      expect(
        service.hijriFor(d(2025, 3, 1)),
        const HijriDate(year: 1446, month: 9, day: 1),
      );
      expect(
        service.hijriFor(d(2025, 3, 30)),
        const HijriDate(year: 1446, month: 10, day: 1),
      );
      expect(
        service.hijriFor(d(2025, 6, 5)),
        const HijriDate(year: 1446, month: 12, day: 9),
      );
      expect(
        service.hijriFor(d(2025, 6, 6)),
        const HijriDate(year: 1446, month: 12, day: 10),
      );
      expect(
        service.hijriFor(d(2025, 6, 26)),
        const HijriDate(year: 1447, month: 1, day: 1),
      );
      expect(
        service.hijriFor(d(2000, 1, 1)),
        const HijriDate(year: 1420, month: 9, day: 24),
      );
      expect(
        service.hijriFor(d(2026, 12, 22)),
        const HijriDate(year: 1448, month: 7, day: 13),
      );
    });

    test('offset moves the displayed Hijri date forward and backward', () {
      final base = service.hijriFor(d(2025, 6, 26))!;
      expect(base, const HijriDate(year: 1447, month: 1, day: 1));

      final plusOne = service.hijriFor(d(2025, 6, 26), offsetDays: 1)!;
      expect(plusOne, const HijriDate(year: 1447, month: 1, day: 2));

      final plusTwo = service.hijriFor(d(2025, 6, 26), offsetDays: 2)!;
      expect(plusTwo, const HijriDate(year: 1447, month: 1, day: 3));

      final minusOne = service.hijriFor(d(2025, 6, 26), offsetDays: -1)!;
      expect(minusOne, const HijriDate(year: 1446, month: 12, day: 29));

      final minusTwo = service.hijriFor(d(2025, 6, 26), offsetDays: -2)!;
      expect(minusTwo.year, 1446);
      expect(minusTwo.month, 12);
    });

    test('month boundaries roll over correctly with offsets', () {
      // 27 June 2025 is 2 Muharram 1447; shifting back 2 days lands on
      // 29 Dhul-Hijjah 1446.
      final result = service.hijriFor(d(2025, 6, 27), offsetDays: -2)!;
      expect(result, const HijriDate(year: 1446, month: 12, day: 29));
      // A positive offset rolls into the next Hijri month.
      expect(
        service.hijriFor(d(2025, 3, 29), offsetDays: 1),
        const HijriDate(year: 1446, month: 10, day: 1),
      );
    });

    test('out-of-range dates return null instead of throwing', () {
      expect(service.hijriFor(d(1900, 1, 1)), isNull);
      expect(service.hijriFor(d(1937, 3, 13)), isNull);
      expect(service.hijriFor(d(2077, 11, 17)), isNull);
      expect(service.hijriFor(d(2200, 1, 1)), isNull);
      expect(service.hijriFor(d(2077, 11, 15)), isNotNull);
      expect(service.hijriFor(d(1937, 3, 14)), isNotNull);
    });

    test('out-of-range with offset can re-enter the supported range', () {
      expect(service.hijriFor(d(1937, 3, 13), offsetDays: 1), isNotNull);
      expect(service.hijriFor(d(2077, 11, 17), offsetDays: -2), isNotNull);
    });
  });

  group('HijriDate formatting', () {
    test('English and Arabic month names', () {
      const date = HijriDate(year: 1448, month: 7, day: 13);
      expect(date.monthName, 'Rajab');
      expect(date.monthNameArabic, 'رَجَب');
      expect(date.formatted, '13 Rajab 1448 AH');
      expect(date.formattedShort, '13 Rajab 1448');
    });

    test('all twelve month names are defined', () {
      expect(kHijriMonthNames, hasLength(12));
      expect(kHijriMonthNamesArabic, hasLength(12));
      expect(kHijriMonthNames.first, 'Muharram');
      expect(kHijriMonthNames[6], 'Rajab');
      expect(kHijriMonthNames[8], 'Ramadan');
      expect(kHijriMonthNames[9], 'Shawwal');
      expect(kHijriMonthNames[10], "Dhul-Qa'dah");
      expect(kHijriMonthNames[11], 'Dhul-Hijjah');
      for (final name in kHijriMonthNames) {
        expect(name, isNotEmpty);
      }
      for (final name in kHijriMonthNamesArabic) {
        expect(name, isNotEmpty);
      }
    });

    test('equality and hashCode are value-based', () {
      const a = HijriDate(year: 1447, month: 9, day: 1);
      const b = HijriDate(year: 1447, month: 9, day: 1);
      const c = HijriDate(year: 1447, month: 9, day: 2);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('Islamic events', () {
    test('ten curated events with unique ids', () {
      expect(kIslamicEvents, hasLength(10));
      expect(kIslamicEvents.map((e) => e.id).toSet(), hasLength(10));
      for (final event in kIslamicEvents) {
        expect(event.title, isNotEmpty);
        expect(event.arabicTitle, isNotEmpty);
        expect(event.description, isNotEmpty);
        expect(event.hijriMonth, inInclusiveRange(1, 12));
        expect(event.hijriDay, inInclusiveRange(1, 30));
      }
      expect(kIslamicEvents.where((e) => e.isPrimary), isNotEmpty);
    });

    test('eventsOn resolves occurrences including Ramadan and both Eids', () {
      final ramadanStart = service.eventsOn(d(2025, 3, 1));
      expect(ramadanStart.map((e) => e.event.id), ['ramadan-begins']);
      expect(ramadanStart.single.hijriDate.month, 9);
      expect(ramadanStart.single.hijriDate.day, 1);
      expect(ramadanStart.single.gregorianDate, d(2025, 3, 1));

      final qadr = service.eventsOn(d(2025, 3, 27));
      expect(qadr.map((e) => e.event.id), ['laylat-al-qadr']);

      final fitr = service.eventsOn(d(2025, 3, 30));
      expect(fitr.map((e) => e.event.id), ['eid-al-fitr']);

      final arafah = service.eventsOn(d(2025, 6, 5));
      expect(arafah.map((e) => e.event.id), ['arafah']);

      final adha = service.eventsOn(d(2025, 6, 6));
      expect(adha.map((e) => e.event.id), ['eid-al-adha']);

      final newYear = service.eventsOn(d(2025, 6, 26));
      expect(newYear.map((e) => e.event.id), ['islamic-new-year']);
    });

    test('non-event dates return an empty list', () {
      expect(service.eventsOn(d(2025, 3, 2)), isEmpty);
      expect(service.eventsOn(d(1900, 1, 1)), isEmpty);
    });

    test('offsetDays shifts which Gregorian day an event lands on', () {
      expect(service.eventsOn(d(2025, 3, 29)), isEmpty);
      final shifted = service.eventsOn(d(2025, 3, 29), offsetDays: 1);
      expect(shifted.map((e) => e.event.id), ['eid-al-fitr']);

      expect(service.eventsOn(d(2025, 3, 31)), isEmpty);
      final shiftedBack = service.eventsOn(d(2025, 3, 31), offsetDays: -1);
      expect(shiftedBack.map((e) => e.event.id), ['eid-al-fitr']);
    });

    test('eventsInMonth lists March 2025 occasions in order', () {
      final events = service.eventsInMonth(2025, 3);
      expect(events.map((e) => e.event.id), [
        'ramadan-begins',
        'laylat-al-qadr',
        'eid-al-fitr',
      ]);
      expect(events.map((e) => e.gregorianDate.day), [1, 27, 30]);
    });

    test('eventsInMonth adapts to the Hijri offset', () {
      final shifted = service.eventsInMonth(2025, 3, offsetDays: -1);
      expect(shifted.map((e) => e.gregorianDate.day), [2, 28, 31]);
    });

    test('upcomingEvents finds the next occasions and respects the limit', () {
      final upcoming = service.upcomingEvents(d(2025, 2, 20), limit: 3);
      expect(upcoming.map((e) => e.event.id), [
        'ramadan-begins',
        'laylat-al-qadr',
        'eid-al-fitr',
      ]);
      expect(upcoming.first.gregorianDate, d(2025, 3, 1));

      final limited = service.upcomingEvents(d(2025, 2, 20), limit: 1);
      expect(limited, hasLength(1));

      // Starting on an event day includes that day.
      final fromEvent = service.upcomingEvents(d(2025, 3, 30), limit: 1);
      expect(fromEvent.single.event.id, 'eid-al-fitr');

      // A window too short to reach any event returns none.
      expect(service.upcomingEvents(d(2025, 3, 2), days: 5), isEmpty);
    });
  });

  group('month and date labels', () {
    test('monthRangeLabel shows one or two Hijri months', () {
      // March 2025 spans Ramadan and Shawwal 1446.
      expect(
        service.monthRangeLabel(2025, 3),
        'Ramadan – Shawwal 1446 AH',
      );
      // January 2027 spans Rajab and Sha'ban 1448.
      expect(
        service.monthRangeLabel(2027, 1),
        'Rajab – Sha\'ban 1448 AH',
      );
      // August 2025 spans Safar and Rabi' al-Awwal 1447.
      expect(
        service.monthRangeLabel(2025, 8),
        'Safar – Rabi\' al-Awwal 1447 AH',
      );
      // December 2026 spans Jumada al-Akhirah and Rajab 1448.
      expect(
        service.monthRangeLabel(2026, 12),
        'Jumada al-Akhirah – Rajab 1448 AH',
      );
      expect(service.monthRangeLabel(1900, 1), 'Hijri date unavailable');
    });

    test('formatHijri returns a formatted date or a fallback', () {
      expect(service.formatHijri(d(2026, 12, 22)), '13 Rajab 1448 AH');
      expect(
        service.formatHijri(d(2026, 12, 22), offsetDays: 1),
        '14 Rajab 1448 AH',
      );
      expect(service.formatHijri(d(1900, 1, 1)), 'Hijri date unavailable');
    });
  });

  group('week grid helpers', () {
    test('weekdaysForGrid rotates from the configured week start', () {
      expect(weekdaysForGrid(DateTime.monday), [1, 2, 3, 4, 5, 6, 7]);
      expect(weekdaysForGrid(DateTime.sunday), [7, 1, 2, 3, 4, 5, 6]);
      expect(weekdaysForGrid(DateTime.saturday), [6, 7, 1, 2, 3, 4, 5]);
    });

    test('weekdayLabelsForGrid matches the weekday order', () {
      expect(weekdayLabelsForGrid(DateTime.monday), [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ]);
      expect(weekdayLabelsForGrid(DateTime.sunday), [
        'Sun',
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
      ]);
      expect(weekdayLabelsForGrid(DateTime.saturday).first, 'Sat');
    });
  });
}
