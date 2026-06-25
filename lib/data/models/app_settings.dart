class AppSettings {
  final int method;
  final int school;
  final bool h12;
  final int hijriOffset;

  const AppSettings({
    this.method = 3,
    this.school = 0,
    this.h12 = true,
    this.hijriOffset = 0,
  });

  AppSettings copyWith({int? method, int? school, bool? h12, int? hijriOffset}) =>
      AppSettings(
        method: method ?? this.method,
        school: school ?? this.school,
        h12: h12 ?? this.h12,
        hijriOffset: hijriOffset ?? this.hijriOffset,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        method: (json['method'] as num?)?.toInt() ?? 3,
        school: (json['school'] as num?)?.toInt() ?? 0,
        h12: (json['h12'] as bool?) ?? true,
        hijriOffset: (json['hijriOffset'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'method': method,
        'school': school,
        'h12': h12,
        'hijriOffset': hijriOffset,
      };
}
