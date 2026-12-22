import 'package:flutter/material.dart';

import '../domain/prayer.dart';

/// Icon used for each prayer across the app.
IconData prayerIcon(Prayer prayer) => switch (prayer) {
  Prayer.fajr => Icons.wb_twilight_rounded,
  Prayer.sunrise => Icons.wb_sunny_outlined,
  Prayer.dhuhr => Icons.light_mode_rounded,
  Prayer.asr => Icons.wb_cloudy_outlined,
  Prayer.maghrib => Icons.wb_twilight_outlined,
  Prayer.isha => Icons.nightlight_round,
};

/// Short description shown under a prayer name in lists.
String prayerSubtitle(Prayer prayer) => switch (prayer) {
  Prayer.fajr => 'Dawn prayer',
  Prayer.sunrise => 'Shuruq · not a salah',
  Prayer.dhuhr => 'Midday prayer',
  Prayer.asr => 'Afternoon prayer',
  Prayer.maghrib => 'Sunset prayer',
  Prayer.isha => 'Night prayer',
};
