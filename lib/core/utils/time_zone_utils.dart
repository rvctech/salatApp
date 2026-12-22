import 'package:timezone/timezone.dart' as tz;

import 'calendar_date.dart';
import 'formatters.dart';

/// Resolves an IANA time zone id, falling back to UTC if it is unknown.
tz.Location resolveTzLocation(String timeZoneId) {
  final locations = tz.timeZoneDatabase.locations;
  if (locations.containsKey(timeZoneId)) {
    return tz.getLocation(timeZoneId);
  }
  return tz.UTC;
}

/// Converts an instant to the wall clock of [timeZoneId].
tz.TZDateTime localTimeIn(DateTime instant, String timeZoneId) {
  return tz.TZDateTime.from(instant, resolveTzLocation(timeZoneId));
}

/// The local calendar date of [instant] in [timeZoneId].
CalendarDate localDateIn(DateTime instant, String timeZoneId) {
  return CalendarDate.fromDateTime(localTimeIn(instant, timeZoneId));
}

/// Local noon of [date] in [timeZoneId], useful for display labels.
tz.TZDateTime localNoonOf(CalendarDate date, String timeZoneId) {
  return tz.TZDateTime(
    resolveTzLocation(timeZoneId),
    date.year,
    date.month,
    date.day,
    12,
  );
}

/// Human-friendly zone label, e.g. `Africa/Nairobi (UTC+03:00)`.
String timeZoneDisplayLabel(String timeZoneId, DateTime instant) {
  final local = localTimeIn(instant, timeZoneId);
  final offset = formatUtcOffset(local.timeZoneOffset);
  final resolved = resolveTzLocation(timeZoneId);
  final id = resolved == tz.UTC && timeZoneId != 'UTC' ? 'UTC' : resolved.name;
  return '$id ($offset)';
}
