import '../constants/prayer_order.dart';
import 'time_utils.dart';

class StatusItem {
  final PrayerItem prayer;
  final int h;
  final int m;
  final int ms;
  final int dayOffset;

  const StatusItem({
    required this.prayer,
    required this.h,
    required this.m,
    required this.ms,
    required this.dayOffset,
  });

  String get key => prayer.key;
  String get name => prayer.name;
  String get arabic => prayer.arabic;
}

({StatusItem next, StatusItem prev}) getStatus(
  List<PrayerItem> order,
  Map<String, String> timings,
  String tz,
  int nowMs,
) {
  StatusItem def(String key, int off) {
    final base = order.firstWhere((o) => o.key == key);
    final hm = parseHM(timings[key] ?? '00:00');
    return StatusItem(
      prayer: base,
      h: hm.h,
      m: hm.m,
      ms: zonedPrayerMs(tz, hm.h, hm.m, off),
      dayOffset: off,
    );
  }

  final first = order.first.key;
  final last = order.last.key;

  final timeline = [
    def(last, -1),
    for (final o in order) def(o.key, 0),
    def(first, 1),
  ];

  int i = 0;
  while (i < timeline.length && timeline[i].ms <= nowMs) { i++; }
  final next = timeline[i.clamp(0, timeline.length - 1)];
  final prev = timeline[(i - 1).clamp(0, timeline.length - 1)];
  return (next: next, prev: prev);
}
