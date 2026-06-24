import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../models/prayer_data.dart';

class AladhanApi {
  final Dio _dio;

  AladhanApi(this._dio);

  Future<PrayerData> fetchTimings({
    required double lat,
    required double lon,
    required int method,
    required int school,
  }) async {
    final url = ApiEndpoints.timings(
      lat: lat,
      lon: lon,
      method: method,
      school: school,
    );
    final res = await _dio.get(url);
    if (res.statusCode != 200) {
      throw Exception('Prayer service error (${res.statusCode})');
    }
    final json = res.data as Map<String, dynamic>;
    final d = json['data'] as Map<String, dynamic>?;
    if (d == null || d['timings'] == null) {
      throw Exception('Unexpected response from prayer service');
    }
    return PrayerData.fromJson(json);
  }
}
