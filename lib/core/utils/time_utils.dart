import 'package:intl/intl.dart';

String cleanTime(String t) {
  final re = RegExp(r'\d{1,2}:\d{2}');
  final m = re.firstMatch(t);
  return m != null ? m.group(0)! : t;
}

({int h, int m}) parseHM(String t) {
  final re = RegExp(r'(\d{1,2}):(\d{2})');
  final m = re.firstMatch(t);
  if (m == null) return (h: 0, m: 0);
  return (h: int.parse(m.group(1)!) % 24, m: int.parse(m.group(2)!));
}

({int year, int month, int day, int hour, int minute, int second})
    getZonedParts(String tz, [DateTime? date]) {
  final d = date ?? DateTime.now();
  final fmt = DateFormat('yyyy-MM-dd HH:mm:ss');
  final local = d.toUtc().add(Duration(hours: _tzOffsetHours(tz, d)));
  final parts = fmt.format(local).split(RegExp(r'[\s:-]'));
  return (
    year: int.parse(parts[0]),
    month: int.parse(parts[1]),
    day: int.parse(parts[2]),
    hour: int.parse(parts[3]) % 24,
    minute: int.parse(parts[4]),
    second: int.parse(parts[5]),
  );
}

int _tzOffsetHours(String tz, DateTime date) {
  try {
    return date.timeZoneOffset.inHours;
  } catch (_) {
    return 0;
  }
}

int zonedNowMs(String tz, [int? epoch]) {
  final e = epoch ?? DateTime.now().millisecondsSinceEpoch;
  final p = getZonedParts(tz, DateTime.fromMillisecondsSinceEpoch(e));
  return DateTime.utc(p.year, p.month, p.day, p.hour, p.minute, p.second)
      .millisecondsSinceEpoch;
}

int zonedPrayerMs(String tz, int h, int m, [int dayOffset = 0]) {
  final p = getZonedParts(tz);
  return DateTime.utc(
          p.year, p.month, p.day + dayOffset, h % 24, m, 0)
      .millisecondsSinceEpoch;
}

String formatHM(int h, int m, bool h12) {
  final mm = m.toString().padLeft(2, '0');
  if (h12) {
    final period = h >= 12 ? 'PM' : 'AM';
    int hr = h % 12;
    if (hr == 0) hr = 12;
    return '$hr:$mm\u00A0$period';
  }
  return '${h.toString().padLeft(2, '0')}:$mm';
}

String zonedClock(String tz, int epoch, bool h12, [bool withSeconds = true]) {
  final p = getZonedParts(tz, DateTime.fromMillisecondsSinceEpoch(epoch));
  final mm = p.minute.toString().padLeft(2, '0');
  final ss = withSeconds ? ':${p.second.toString().padLeft(2, '0')}' : '';
  if (h12) {
    final period = p.hour >= 12 ? 'PM' : 'AM';
    int hr = p.hour % 12;
    if (hr == 0) hr = 12;
    return '$hr:$mm$ss\u00A0$period';
  }
  return '${p.hour.toString().padLeft(2, '0')}:$mm$ss';
}

({int h, int m, int s}) countdown(int ms) {
  int t = ms ~/ 1000;
  if (t < 0) t = 0;
  final h = t ~/ 3600;
  t -= h * 3600;
  final m = t ~/ 60;
  final s = t - m * 60;
  return (h: h, m: m, s: s);
}
