class AppSettings {
  final int method;
  final int school;
  final bool h12;

  const AppSettings({
    this.method = 3,
    this.school = 0,
    this.h12 = true,
  });

  AppSettings copyWith({int? method, int? school, bool? h12}) =>
      AppSettings(
        method: method ?? this.method,
        school: school ?? this.school,
        h12: h12 ?? this.h12,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        method: (json['method'] as num?)?.toInt() ?? 3,
        school: (json['school'] as num?)?.toInt() ?? 0,
        h12: (json['h12'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'method': method,
        'school': school,
        'h12': h12,
      };
}
