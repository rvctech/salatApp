class PrayerData {
  final Map<String, String> timings;
  final String readable;
  final String hijri;
  final String hijriDay;
  final String hijriMonthEn;
  final String hijriMonthAr;
  final String hijriYear;
  final String hijriWeekday;
  final String gregorian;
  final String weekday;
  final String timezone;
  final int method;
  final double latitude;
  final double longitude;

  const PrayerData({
    required this.timings,
    required this.readable,
    required this.hijri,
    required this.hijriDay,
    required this.hijriMonthEn,
    required this.hijriMonthAr,
    required this.hijriYear,
    required this.hijriWeekday,
    required this.gregorian,
    required this.weekday,
    required this.timezone,
    required this.method,
    required this.latitude,
    required this.longitude,
  });

  factory PrayerData.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>;
    final g = d['date']['gregorian'] as Map<String, dynamic>;
    final h = d['date']['hijri'] as Map<String, dynamic>;
    final meta = d['meta'] as Map<String, dynamic>;
    return PrayerData(
      timings: Map<String, String>.from(d['timings'] as Map),
      readable: d['date']['readable'] as String,
      hijri: '${h['day']} ${h['month']['en']} ${h['year']}',
      hijriDay: h['day'] as String,
      hijriMonthEn: h['month']['en'] as String,
      hijriMonthAr: h['month']['ar'] as String,
      hijriYear: h['year'] as String,
      hijriWeekday: h['weekday']['en'] as String,
      gregorian: '${g['day']} ${g['month']['en']} ${g['year']}',
      weekday: g['weekday']['en'] as String,
      timezone: meta['timezone'] as String,
      method: meta['method']['id'] as int,
      latitude: (meta['latitude'] as num).toDouble(),
      longitude: (meta['longitude'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'timings': timings,
        'readable': readable,
        'hijri': hijri,
        'hijriDay': hijriDay,
        'hijriMonthEn': hijriMonthEn,
        'hijriMonthAr': hijriMonthAr,
        'hijriYear': hijriYear,
        'hijriWeekday': hijriWeekday,
        'gregorian': gregorian,
        'weekday': weekday,
        'timezone': timezone,
        'method': method,
        'latitude': latitude,
        'longitude': longitude,
      };
}
