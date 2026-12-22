import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/qibla.dart';
import '../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../settings/domain/app_settings.dart';
import 'calculation_method.dart';
import 'prayer.dart';
import 'prayer_calculation.dart';
import 'prayer_day.dart';

/// Plain-text timetable formatting used by the share sheet. Pure so it can
/// be unit tested without platform channels.
String buildMonthlyShareText({
  required String locationName,
  required int year,
  required int month,
  required List<PrayerDay> days,
  required PrayerCalculationConfig config,
  required bool use24Hour,
  required bool showSunrise,
  bool includeHeader = true,
}) {
  final method = calculationMethodById(config.methodId);
  final buffer = StringBuffer();
  if (includeHeader) {
    buffer.writeln('$kAppName — Prayer Times');
    buffer.writeln(locationName);
    buffer.writeln(formatMonthYear(year, month));
    buffer.writeln(
      '${method.name} (${method.fajrIshaSummary}) · '
      '${config.asrMethod == AsrMethod.hanafi ? 'Hanafi' : 'Standard'} Asr',
    );
    if (config.adjustments.isModified) {
      buffer.writeln('Includes per-prayer minute adjustments.');
    }
    buffer.writeln();
  }
  for (final day in days) {
    final weekday = weekdayShortName(day.date.weekday);
    buffer.write('$weekday ${day.date.day}: ');
    final parts = <String>[];
    for (final prayer in Prayer.timetableOrder) {
      if (prayer == Prayer.sunrise && !showSunrise) continue;
      final time = day.timeFor(prayer);
      final label = prayer == Prayer.sunrise ? 'Sunrise' : prayer.displayName;
      parts.add(
        '$label ${time == null ? '—' : formatClock(time, use24Hour: use24Hour)}',
      );
    }
    buffer.writeln(parts.join(' · '));
  }
  if (includeHeader) {
    buffer.writeln();
    buffer.writeln(
      'Calculated offline on-device. Times are estimates; follow your local '
      'mosque where it differs.',
    );
  }
  return buffer.toString().trimRight();
}

/// Share text for a single day (used from the Home / daily timetable).
String buildDayShareText({
  required String locationName,
  required PrayerDay day,
  required PrayerCalculationConfig config,
  required bool use24Hour,
  required bool showSunrise,
  required int hijriOffset,
  String? qiblaLine,
}) {
  const hijri = HijriCalendarService();
  final method = calculationMethodById(config.methodId);
  final buffer = StringBuffer()
    ..writeln('$kAppName — Prayer Times')
    ..writeln(locationName)
    ..writeln(formatFullDate(day.date))
    ..writeln(hijri.formatHijri(day.date, offsetDays: hijriOffset))
    ..writeln()
    ..writeln(
      '${method.name} · '
      '${config.asrMethod == AsrMethod.hanafi ? 'Hanafi' : 'Standard'} Asr',
    )
    ..writeln();
  for (final prayer in Prayer.timetableOrder) {
    if (prayer == Prayer.sunrise && !showSunrise) continue;
    final time = day.timeFor(prayer);
    final label = prayer == Prayer.sunrise
        ? 'Sunrise (not a salah)'
        : prayer.displayName;
    buffer.writeln(
      '$label: ${time == null ? '—' : formatClock(time, use24Hour: use24Hour)}',
    );
  }
  if (qiblaLine != null && qiblaLine.isNotEmpty) {
    buffer.writeln();
    buffer.writeln(qiblaLine);
  }
  buffer.writeln();
  buffer.writeln('Calculated offline on-device with Salat.');
  return buffer.toString();
}

/// Compact Qibla line used by the daily share text. Kept separate because the
/// bearing depends on coordinates rather than the prayer day.
String shareQiblaLine({required double latitude, required double longitude}) {
  final bearing = qiblaBearing(latitude: latitude, longitude: longitude);
  return 'Qibla from true north: ${formatBearing(bearing)} '
      '(${cardinalDirectionWord(bearing)})';
}

String cardinalDirectionWord(double bearing) {
  final words = qiblaDirectionWords(bearing);
  return words.isEmpty
      ? ''
      : words[0].toUpperCase() + words.substring(1);
}

/// Computes the reminder count summary shown in Settings.
String reminderSummary(AppSettings settings) {
  if (!settings.notificationsEnabled) return 'Off';
  final count = settings.enabledReminderCount;
  if (count == 0) return 'On · no prayers selected';
  return 'On · $count of ${Prayer.salahPrayers.length} prayers';
}

/// Hijri date label for a [CalendarDate] using settings.
String hijriLabel(
  CalendarDate date,
  int offsetDays, {
  HijriCalendarService service = const HijriCalendarService(),
}) => service.formatHijri(date, offsetDays: offsetDays);
