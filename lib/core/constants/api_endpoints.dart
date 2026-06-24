class ApiEndpoints {
  ApiEndpoints._();

  static const String aladhan = 'https://api.aladhan.com/v1';
  static const String nominatim = 'https://nominatim.openstreetmap.org';

  static String timings({
    required double lat,
    required double lon,
    required int method,
    required int school,
  }) =>
      '$aladhan/timings?latitude=$lat&longitude=$lon&method=$method&school=$school';

  static String search({required String query}) {
    final q = Uri.encodeComponent(query.trim());
    return '$nominatim/search?format=jsonv2&addressdetails=1&limit=6&accept-language=en&q=$q';
  }

  static String reverse({required double lat, required double lon}) =>
      '$nominatim/reverse?format=jsonv2&zoom=10&accept-language=en&lat=$lat&lon=$lon';
}
