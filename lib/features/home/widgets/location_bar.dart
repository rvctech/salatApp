import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/hijri_utils.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/prayer_data.dart';
import '../../../widgets/icons/app_icons.dart';
import '../../../widgets/info_tile.dart';
import '../providers/clock_provider.dart';

class LocationBar extends ConsumerWidget {
  final LocationInfo location;
  final PrayerData data;
  final int hijriOffset;

  const LocationBar({
    super.key,
    required this.location,
    required this.data,
    this.hijriOffset = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tz = data.timezone;
    final nowAsync = ref.watch(clockProvider);
    final now = nowAsync.valueOrNull ?? DateTime.now().millisecondsSinceEpoch;
    final clock = tz.isNotEmpty ? zonedClock(tz, now, true) : '—';

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white10),
        borderRadius: BorderRadius.circular(24),
        color: AppColors.whiteOpacity4,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.gold25,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.gold25),
                      ),
                      child: Center(
                        child: AppIcons.pin(size: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location.label,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.cream,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            location.sublabel ??
                                (location.source == LocationSource.geo
                                    ? 'Detected location'
                                    : 'Saved location'),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.cream50,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: InfoTile(
                        icon: AppIcons.clock(16),
                        label: AppStrings.localTime,
                        value: clock,
                        sub: tz,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InfoTile(
                        icon: AppIcons.sparkle(size: 16),
                        label: AppStrings.hijriDate,
                        value: adjustedHijri(
                          data.hijriDay,
                          data.hijriMonthEn,
                          data.hijriYear,
                          hijriOffset,
                        ),
                        gold: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InfoTile(
                        icon: AppIcons.calendar(size: 16),
                        label: AppStrings.gregorian,
                        value: data.weekday,
                        sub: data.gregorian,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
