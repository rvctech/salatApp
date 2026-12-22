import '../../../core/l10n/app_language.dart';
import 'dart:math' as math;

import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/utils/angle_math.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/qibla.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_mark.dart';
import '../../../shared/widgets/state_views.dart';
import '../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../location/application/location_controller.dart';
import '../../location/presentation/city_picker.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/calculation_method.dart';
import '../../prayer_times/domain/next_prayer.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../../prayer_times/domain/prayer_day.dart';
import '../../prayer_times/presentation/widgets/prayer_time_row.dart';
import '../../qibla/application/qibla_providers.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import 'widgets/next_prayer_card.dart';

/// Home dashboard: location and dates, the next-prayer countdown, today's
/// timetable and a quick Qibla shortcut.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Lets the user decide how to set their location: a one-time GPS fix or a
  /// manual city from the offline list.
  Future<void> _chooseLocation(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<_LocationChoice>(
      context: context,
      useSafeArea: true,
      builder: (_) => const _LocationChoiceSheet(),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _LocationChoice.gps:
        await _useGpsLocation(context, ref);
      case _LocationChoice.manual:
        await _pickCity(context, ref);
    }
  }

  Future<void> _useGpsLocation(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(locationControllerProvider.notifier);
    final ok = await controller.useDeviceLocation();
    if (!context.mounted) return;
    messenger.hideCurrentSnackBar();
    if (ok) {
      final active = ref.read(activeLocationProvider);
      messenger.showSnackBar(
        SnackBar(content: Text('Location set to ${active.fullName}')),
      );
    } else {
      final error = ref.read(locationControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? "We couldn't determine your location. Please choose a "
                      'city manually.'
                : '${locationErrorMessage(error)} Choose a city manually '
                      'instead.',
          ),
        ),
      );
    }
  }

  Future<void> _pickCity(BuildContext context, WidgetRef ref) async {
    final active = ref.read(activeLocationProvider);
    final city = await showCityPickerSheet(context, selectedCityId: active.id);
    if (city == null) return;
    final now = ref.read(clockProvider)();
    ref
        .read(settingsControllerProvider.notifier)
        .setActiveLocation(city.toSavedLocation(now: now));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Location set to ${city.fullName}')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final location = ref.watch(activeLocationProvider);
    final settings = ref.watch(settingsControllerProvider);
    final today = ref.watch(todayInLocationProvider);
    final now = ref.watch(nowProvider);
    final todayAsync = ref.watch(todayPrayerDayProvider);
    final next = ref.watch(nextPrayerProvider);
    final online = ref.watch(onlineStatusProvider).asData?.value ?? true;
    final hijri = const HijriCalendarService().hijriFor(
      today,
      offsetDays: settings.hijriOffset,
    );

    return SalatBackground(
      child: ListView(
        key: const ValueKey('home-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          _HomeHeader(
            location: location,
            onLocationTap: () => _chooseLocation(context, ref),
          ),
          const SizedBox(height: 14),
          _DateBlock(today: today, hijri: hijri),
          if (location.source == LocationSource.defaultLocation) ...[
            const SizedBox(height: 14),
            InlineNotice(
              key: const ValueKey('default-location-notice'),
              icon: Icons.info_outline_rounded,
              color: p.gold,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              message:
                  'You are viewing ${location.fullName} as the default location. '
                  'Tap the location above to choose your own city — or use your '
                  'device location.',
            ),
          ],
          if (!online) ...[
            const SizedBox(height: 12),
            InlineNotice(
              key: const ValueKey('offline-notice'),
              icon: Icons.cloud_off_rounded,
              color: p.warning,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              message:
                  "You're offline. Salat keeps working — prayer times, the "
                  'Qibla bearing and the Hijri calendar are all calculated or '
                  'stored on your device.',
            ),
          ],
          const SizedBox(height: 16),
          todayAsync.when(
            loading: () => const SalatCard(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: LoadingView(message: 'Calculating prayer times…'),
            ),
            error: (error, _) => SalatCard(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: ErrorView(
                title: 'Could not calculate prayer times',
                message:
                    'Something went wrong while calculating today’s times. '
                    'Your location and settings are safe — try again.',
                compact: true,
                onRetry: () {
                  ref.invalidate(todayPrayerDayProvider);
                  ref.invalidate(tomorrowPrayerDayProvider);
                  ref.invalidate(yesterdayPrayerDayProvider);
                },
              ),
            ),
            data: (day) => _HomeContent(
              day: day,
              next: next,
              now: now,
              location: location,
              settings: settings,
              onOpenMonthly: () => context.go('/times'),
              onOpenCalculation: () => context.push('/settings/calculation'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.day,
    required this.next,
    required this.now,
    required this.location,
    required this.settings,
    required this.onOpenMonthly,
    required this.onOpenCalculation,
  });

  final PrayerDay day;
  final NextPrayerInfo? next;
  final DateTime now;
  final SavedLocation location;
  final AppSettings settings;
  final VoidCallback onOpenMonthly;
  final VoidCallback onOpenCalculation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final nextInfo = next;
    final config = ref.watch(calculationConfigProvider);
    final method = calculationMethodById(config.methodId);
    final bearing = ref.watch(qiblaBearingProvider);
    final distance = ref.watch(qiblaDistanceProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (nextInfo != null)
          NextPrayerCard(next: nextInfo, now: now, use24Hour: settings.use24Hour)
        else
          const SalatCard(
            child: InlineNotice(
              icon: Icons.info_outline_rounded,
              message:
                  'Prayer times could not be determined for this date with the '
                  'current high-latitude rule. Try another high-latitude rule '
                  'in Settings → Calculation.',
            ),
          ),
        const SizedBox(height: 14),
        _QiblaQuickCard(bearing: bearing, distanceKm: distance),
        const SizedBox(height: 22),
        SectionHeader(
          title: "Today's prayer times",
          subtitle: location.fullName,
          trailing: TextButton(
            onPressed: onOpenMonthly,
            child: const Text('Monthly view'),
          ),
        ),
        ..._buildTimetable(context, config),
        const SizedBox(height: 18),
        SalatCard(
          key: const ValueKey('home-calculation-card'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: onOpenCalculation,
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.calculate_outlined, size: 20, color: p.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      method.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${method.fajrIshaSummary} · '
                      '${config.asrMethod == AsrMethod.hanafi ? 'Hanafi' : 'Standard'} Asr',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_outlined, size: 13, color: p.textMuted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                'Calculated on this device · works offline',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textMuted,
                  letterSpacing: 0.1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildTimetable(
    BuildContext context,
    PrayerCalculationConfig config,
  ) {
    final rows = <Widget>[];
    for (final prayer in Prayer.timetableOrder) {
      if (prayer == Prayer.sunrise) {
        if (!settings.showSunrise) continue;
        final sunrise = day.sunrise;
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SunriseInfoRow(
              time: sunrise,
              use24Hour: settings.use24Hour,
              adjustmentMinutes: config.adjustments.forPrayer(Prayer.sunrise),
              passed: sunrise != null && !sunrise.isAfter(now),
            ),
          ),
        );
        continue;
      }
      final time = day.timeFor(prayer);
      final isNext = next?.prayer == prayer;
      final isPassed = time != null && !time.isAfter(now) && !isNext;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PrayerTimeRow(
            prayer: prayer,
            time: time,
            use24Hour: settings.use24Hour,
            isNext: isNext,
            isPassed: isPassed,
            adjustmentMinutes: config.adjustments.forPrayer(prayer),
          ),
        ),
      );
    }
    return rows;
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.location, required this.onLocationTap});

  final SavedLocation location;
  final VoidCallback onLocationTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SalatMark(size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Salat',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    'مواقيت الصلاة',
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabic(
                      size: 14,
                      color: p.gold,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            // No settings shortcut here on purpose: Settings is one of the
            // five bottom-bar tabs, so a second entry in this header would be
            // a duplicate.
          ],
        ),
        const SizedBox(height: 14),
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('home-location-button'),
            onTap: onLocationTap,
            borderRadius: BorderRadius.circular(999),
            child: Ink(
              padding: const EdgeInsets.fromLTRB(11, 8, 10, 8),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    location.isDeviceLocation
                        ? Icons.my_location_rounded
                        : Icons.location_on_rounded,
                    size: 17,
                    color: p.gold,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      location.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (location.source == LocationSource.defaultLocation) ...[
                    const SizedBox(width: 7),
                    StatusPill(
                      label: 'Default',
                      background: p.surfaceAlt,
                      foreground: p.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      textStyle: TextStyle(
                        fontFamily: context.fonts.bodyFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(width: 4),
                  Icon(Icons.expand_more_rounded, size: 18, color: p.textMuted),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.today, required this.hijri});

  final CalendarDate today;
  final HijriDate? hijri;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.today_rounded, size: 15, color: p.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                formatFullDate(today),
                key: const ValueKey('home-gregorian-date'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: p.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (hijri != null)
          Row(
            children: [
              Flexible(
                child: Text(
                  hijri!.formatted,
                  key: const ValueKey('home-hijri-date'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.isDark ? p.gold : p.accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                hijri!.monthNameArabic,
                textDirection: TextDirection.rtl,
                style: AppTypography.arabic(
                  size: 19,
                  color: p.isDark ? p.gold : p.accent,
                  height: 1.3,
                ),
              ),
            ],
          )
        else
          Text(
            'Hijri date unavailable for this year',
            key: const ValueKey('home-hijri-date'),
            style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
          ),
      ],
    );
  }
}

class _QiblaQuickCard extends StatelessWidget {
  const _QiblaQuickCard({required this.bearing, required this.distanceKm});

  final double bearing;
  final double distanceKm;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final direction = qiblaDirectionWords(bearing);
    return SalatCard(
      key: const ValueKey('qibla-quick-card'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 22,
      onTap: () => context.go('/qibla'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.heroStart, p.heroEnd],
              ),
              border: Border.all(color: p.gold.withValues(alpha: 0.35)),
            ),
            child: Transform.rotate(
              angle: bearing * math.pi / 180,
              child: Icon(
                Icons.navigation_rounded,
                size: 22,
                color: p.goldSoft,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Qibla direction',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatBearing(bearing)} ${cardinalDirection8(bearing)} · '
                  '$direction · ${formatKilometres(distanceKm)} to Makkah',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
        ],
      ),
    );
  }
}

enum _LocationChoice { gps, manual }

/// Bottom sheet asking whether to use a one-time GPS fix or pick a city
/// manually. Both options are available everywhere location is chosen.
class _LocationChoiceSheet extends StatelessWidget {
  const _LocationChoiceSheet();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 20),
      child: Column(
        key: const ValueKey('location-source-sheet'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Location',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: tr('Close'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Use your device’s GPS for a one-time fix, or choose a city '
            'manually. Both work fully offline and your location never leaves '
            'this device.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          _LocationOption(
            key: const ValueKey('location-use-gps'),
            icon: Icons.my_location_rounded,
            title: 'Use my current location',
            subtitle: 'One-time GPS fix · nothing is uploaded',
            onTap: () => Navigator.of(context).pop(_LocationChoice.gps),
          ),
          const SizedBox(height: 8),
          _LocationOption(
            key: const ValueKey('location-choose-manual'),
            icon: Icons.travel_explore_rounded,
            title: 'Choose a city manually',
            subtitle: 'Search 31,000+ cities offline — no internet needed',
            onTap: () => Navigator.of(context).pop(_LocationChoice.manual),
          ),
        ],
      ),
    );
  }
}

class _LocationOption extends StatelessWidget {
  const _LocationOption({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 21, color: p.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
