import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/saved_location.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../../prayer_times/domain/prayer_day.dart';
import '../../settings/domain/app_settings.dart';

/// A single reminder ready to hand to the platform notification scheduler.
@immutable
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.prayer,
    required this.date,
    required this.scheduledAt,
    required this.minutesBefore,
    required this.style,
    required this.title,
    required this.body,
  });

  /// Stable notification ID (date + prayer slot), so refreshing the schedule
  /// overwrites rather than duplicates pending reminders.
  final int id;
  final Prayer prayer;
  final CalendarDate date;

  /// Local time zone-aware instant at which the reminder fires.
  final tz.TZDateTime scheduledAt;
  final int minutesBefore;
  final ReminderStyle style;
  final String title;
  final String body;

  String get payload => 'prayer:${prayer.key}:${date.iso}';

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.prayer == prayer &&
      other.date == date &&
      other.scheduledAt == scheduledAt &&
      other.minutesBefore == minutesBefore &&
      other.style == style &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode =>
      Object.hash(id, prayer, date, scheduledAt, minutesBefore, style, title, body);

  @override
  String toString() =>
      'PlannedReminder($id ${prayer.displayName} ${scheduledAt.toIso8601String()} '
      '(${style.id}))';
}

/// Deterministic notification ID for a prayer on a date.
///
/// Layout: `YYMMDD * 10 + prayerSlot` (slot 1..5). Stays well below the
/// 32-bit Android notification ID limit and never collides with
/// [kTestNotificationId].
int reminderIdFor(CalendarDate date, Prayer prayer) {
  final slot = Prayer.salahPrayers.indexOf(prayer) + 1;
  final year = (date.year - 2000).clamp(0, 99);
  final dayCode = year * 10000 + date.month * 100 + date.day;
  return dayCode * 10 + slot;
}

/// Builds the upcoming reminder schedule. Pure and deterministic.
///
/// [days] should contain consecutive prayer days starting from the local
/// date of [now] at the location. Past triggers (or triggers within
/// [kNotificationScheduleLead]) are skipped. At most [maxNotifications] are
/// returned, and each ID appears only once.
List<PlannedReminder> buildReminderPlan({
  required String locationName,
  required List<PrayerDay> days,
  required Map<Prayer, PrayerReminder> reminders,
  required bool notificationsEnabled,
  required DateTime now,
  required bool use24Hour,
  int maxNotifications = 60,
}) {
  if (!notificationsEnabled) return const [];
  final cutoff = now.add(kNotificationScheduleLead);
  final seenIds = <int>{};
  final plan = <PlannedReminder>[];

  for (final day in days) {
    for (final prayer in Prayer.salahPrayers) {
      final reminder = reminders[prayer] ?? AppSettings.defaultReminder;
      if (!reminder.enabled) continue;
      final prayerTime = day.timeFor(prayer);
      if (prayerTime == null) continue;

      final trigger = prayerTime.subtract(
        Duration(minutes: reminder.minutesBefore),
      );
      if (!trigger.isAfter(cutoff)) continue;

      final id = reminderIdFor(day.date, prayer);
      if (!seenIds.add(id)) continue;

      final clock = formatClock(prayerTime, use24Hour: use24Hour);
      final String title;
      final String body;
      if (reminder.minutesBefore <= 0) {
        title = '${prayer.displayName} time · $clock';
        body = 'It is time for ${prayer.displayName} in $locationName.';
      } else {
        final remaining = formatRemainingWords(
          Duration(minutes: reminder.minutesBefore),
        );
        title = '${prayer.displayName} in $remaining';
        body = '${prayer.displayName} begins at $clock in $locationName.';
      }

      plan.add(
        PlannedReminder(
          id: id,
          prayer: prayer,
          date: day.date,
          scheduledAt: trigger,
          minutesBefore: reminder.minutesBefore,
          style: reminder.style,
          title: title,
          body: body,
        ),
      );
      if (plan.length >= maxNotifications) return plan;
    }
  }

  plan.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return plan;
}

/// Stable fingerprint of every input that affects the reminder schedule.
/// The scheduler skips platform work when this has not changed.
String reminderPlanSignature({
  required SavedLocation location,
  required PrayerCalculationConfig config,
  required Map<Prayer, PrayerReminder> reminders,
  required bool notificationsEnabled,
  required AlertSound alertSound,
  AdhanVoice adhanVoice = AdhanVoice.classic,
  required bool use24Hour,
  required CalendarDate fromDate,
  required String engineVersion,
  int horizonDays = kNotificationHorizonDays,
}) {
  final parts = <String>[
    'enabled=$notificationsEnabled',
    'sound=${alertSound.id}',
    'voice=${adhanVoice.id}',
    'from=${fromDate.iso}',
    'horizon=$horizonDays',
    'engine=$engineVersion',
    'loc=${location.id}|${location.displayName}|${location.latitude.toStringAsFixed(5)}|'
        '${location.longitude.toStringAsFixed(5)}|${location.timeZoneId}|'
        '${location.countryCode}',
    'method=${config.methodId}|${config.asrMethod.name}|'
        '${config.highLatitudeRule.name}|${config.adjustments.cacheToken}',
    'clock=${use24Hour ? 24 : 12}',
  ];
  for (final prayer in Prayer.salahPrayers) {
    final reminder = reminders[prayer] ?? AppSettings.defaultReminder;
    parts.add(
      '${prayer.key}=${reminder.enabled}:${reminder.minutesBefore}:'
      '${reminder.style.id}',
    );
  }
  return parts.join(';');
}
