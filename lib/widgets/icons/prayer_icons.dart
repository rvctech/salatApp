import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

abstract class PrayerIcons {
  static Widget fajr({double size = 24, Color? color}) => Icon(
        Icons.brightness_4,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget sunrise({double size = 24, Color? color}) => Icon(
        Icons.wb_sunny,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget dhuhr({double size = 24, Color? color}) => Icon(
        Icons.light_mode,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget asr({double size = 24, Color? color}) => Icon(
        Icons.wb_cloudy,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget maghrib({double size = 24, Color? color}) => Icon(
        Icons.nightlight_round,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget isha({double size = 24, Color? color}) => Icon(
        Icons.dark_mode,
        size: size,
        color: color ?? AppColors.gold,
      );
}

typedef PrayerIconBuilder = Widget Function({double size, Color? color});

final Map<String, PrayerIconBuilder> prayerIconMap = {
  'Fajr': PrayerIcons.fajr,
  'Sunrise': PrayerIcons.sunrise,
  'Dhuhr': PrayerIcons.dhuhr,
  'Asr': PrayerIcons.asr,
  'Maghrib': PrayerIcons.maghrib,
  'Isha': PrayerIcons.isha,
};
