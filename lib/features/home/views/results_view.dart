import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/prayer_order.dart';
import '../../../core/utils/prayer_status.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/prayer_data.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/clock_provider.dart';
import '../widgets/location_bar.dart';
import '../widgets/next_prayer_card.dart';
import '../widgets/prayer_grid.dart';
import '../widgets/qibla_compass.dart';

class ResultsView extends ConsumerWidget {
  final PrayerData data;
  final LocationInfo location;

  const ResultsView({
    super.key,
    required this.data,
    required this.location,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tz = data.timezone;
    final nowAsync = ref.watch(clockProvider);
    final now = nowAsync.valueOrNull ?? DateTime.now().millisecondsSinceEpoch;
    final nowMs = zonedNowMs(tz, now);

    final settingsAsync = ref.watch(settingsProvider);
    final hijriOffset = settingsAsync.valueOrNull?.hijriOffset ?? 0;

    final salahStatus = getStatus(salahOrder, data.timings, tz, nowMs);
    final prayerStatus = getStatus(prayerOrder, data.timings, tz, nowMs);

    final remaining = countdown(salahStatus.next.ms - nowMs);
    final span = max(1, salahStatus.next.ms - salahStatus.prev.ms);
    final progress = ((nowMs - salahStatus.prev.ms) / span).clamp(0.0, 1.0);
    final nextTime =
        formatHM(salahStatus.next.h, salahStatus.next.m, true);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Bismillah
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, AppColors.gold50],
                      ),
                    ),
                  ),
                ),
                  Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    AppStrings.bismillah,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 22,
                      color: AppColors.goldSoft,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.gold50, Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Location bar
          LocationBar(location: location, data: data, hijriOffset: hijriOffset),
          const SizedBox(height: 16),
          // Next prayer
          NextPrayerCard(
            next: salahStatus.next,
            formattedTime: nextTime,
            remaining: remaining,
            progress: progress,
          ),
          const SizedBox(height: 16),
          // Prayer grid
          PrayerGrid(
            items: prayerOrder,
            timings: data.timings,
            nextSalah: salahStatus.next,
            prevSalah: salahStatus.prev,
            nextEvent: prayerStatus.next,
            tz: tz,
            h12: true,
          ),
          const SizedBox(height: 16),
          // Qibla
          QiblaCompass(lat: location.lat, lon: location.lon),
          const SizedBox(height: 32),
          // Footer
          Text(
            AppStrings.prayerByAladhan,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.cream35,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
