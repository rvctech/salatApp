import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/services/share_service.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../application/prayer_providers.dart';
import '../domain/calculation_method.dart';
import '../domain/next_prayer.dart';
import '../domain/prayer.dart';
import '../domain/prayer_calculation.dart';
import '../domain/prayer_day.dart';
import '../domain/timetable_share.dart';
import 'widgets/prayer_time_row.dart';

enum _TimesView { daily, monthly }

/// Prayer Times: daily timetable and monthly table, both generated offline.
///
/// Reached from Home's "Monthly view" button (pushed above the tabs, opened
/// straight on the monthly table) or by deep link. Today's timetable is shown
/// on Home, so this page carries the monthly table, the full summary and
/// sharing for both views.
class PrayerTimesScreen extends ConsumerStatefulWidget {
  const PrayerTimesScreen({super.key, this.startMonthly = false});

  /// When true the page opens on the monthly table instead of the daily view.
  final bool startMonthly;

  @override
  ConsumerState<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends ConsumerState<PrayerTimesScreen> {
  late _TimesView _view = widget.startMonthly
      ? _TimesView.monthly
      : _TimesView.daily;
  MonthKey? _selectedMonth;
  bool _sharing = false;

  MonthKey _currentMonth() {
    final today = ref.read(todayInLocationProvider);
    return MonthKey(today.year, today.month);
  }

  MonthKey _displayedMonth() => _selectedMonth ?? _currentMonth();

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final settings = ref.read(settingsControllerProvider);
      final location = settings.activeLocation;
      final shareService = ref.read(shareServiceProvider);
      final bool ok;
      if (_view == _TimesView.daily) {
        final day = await ref.read(todayPrayerDayProvider.future);
        final text = buildDayShareText(
          locationName: location.fullName,
          day: day,
          config: settings.calculation,
          use24Hour: settings.use24Hour,
          showSunrise: settings.showSunrise,
          hijriOffset: settings.hijriOffset,
          qiblaLine: shareQiblaLine(
            latitude: location.latitude,
            longitude: location.longitude,
          ),
        );
        ok = await shareService.shareText(
          text: text,
          subject: 'Prayer times — ${location.fullName}',
        );
      } else {
        final month = _displayedMonth();
        final days = await ref.read(monthPrayerDaysProvider(month).future);
        final text = buildMonthlyShareText(
          locationName: location.fullName,
          year: month.year,
          month: month.month,
          days: days,
          config: settings.calculation,
          use24Hour: settings.use24Hour,
          showSunrise: settings.showSunrise,
        );
        ok = await shareService.shareText(
          text: text,
          subject:
              'Prayer timetable — ${formatMonthYear(month.year, month.month)}',
        );
      }
      if (!ok && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Sharing is not available on this device.'),
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Could not prepare the timetable to share.'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final location = ref.watch(activeLocationProvider);
    final settings = ref.watch(settingsControllerProvider);

    return SalatBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 14, 0),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('times-back-button'),
                  tooltip: tr('Back'),
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Prayer Times',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${location.fullName} · calculated on this device',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('share-timetable-button'),
                  tooltip: _view == _TimesView.daily
                      ? tr("Share today's timetable")
                      : tr('Share monthly timetable'),
                  onPressed: _sharing ? null : _share,
                  icon: _sharing
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: p.primary,
                          ),
                        )
                      : const Icon(Icons.ios_share_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SegmentedButton<_TimesView>(
              key: const ValueKey('times-view-toggle'),
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              segments: const [
                ButtonSegment(
                  value: _TimesView.daily,
                  label: Text('Daily'),
                  icon: Icon(Icons.today_rounded, size: 18),
                ),
                ButtonSegment(
                  value: _TimesView.monthly,
                  label: Text('Monthly'),
                  icon: Icon(Icons.calendar_view_month_rounded, size: 18),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (selection) {
                setState(() => _view = selection.first);
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _view == _TimesView.daily
                ? _DailyTimesView(
                    location: location,
                    settings: settings,
                    onEditCalculation: () =>
                        context.push('/settings/calculation'),
                    onEditAdjustments: () => context.push('/settings/adjustments'),
                  )
                : _MonthlyTimesView(
                    location: location,
                    settings: settings,
                    month: _displayedMonth(),
                    currentMonth: _currentMonth(),
                    onMonthChanged: (month) =>
                        setState(() => _selectedMonth = month),
                    onJumpToCurrent: () => setState(() => _selectedMonth = null),
                  ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- Daily view

class _DailyTimesView extends ConsumerWidget {
  const _DailyTimesView({
    required this.location,
    required this.settings,
    required this.onEditCalculation,
    required this.onEditAdjustments,
  });

  final SavedLocation location;
  final AppSettings settings;
  final VoidCallback onEditCalculation;
  final VoidCallback onEditAdjustments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final today = ref.watch(todayInLocationProvider);
    final now = ref.watch(nowProvider);
    final todayAsync = ref.watch(todayPrayerDayProvider);
    final next = ref.watch(nextPrayerProvider);
    final config = settings.calculation;
    final method = calculationMethodById(config.methodId);
    final hijri = const HijriCalendarService().hijriFor(
      today,
      offsetDays: settings.hijriOffset,
    );

    return todayAsync.when(
      loading: () => const LoadingView(message: 'Calculating prayer times…'),
      error: (error, _) => ErrorView(
        title: 'Could not calculate today’s times',
        message:
            'The offline calculation engine hit an unexpected problem. '
            'Please try again.',
        onRetry: () {
          ref.invalidate(todayPrayerDayProvider);
          ref.invalidate(tomorrowPrayerDayProvider);
          ref.invalidate(yesterdayPrayerDayProvider);
        },
      ),
      data: (day) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          SalatCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.16),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.calendar_today_rounded,
                    size: 21,
                    color: p.gold,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatFullDate(today),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hijri?.formatted ?? 'Hijri date unavailable',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.isDark ? p.gold : p.accent,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (next != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'UP NEXT',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9.5,
                          letterSpacing: 1.1,
                          color: p.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        next.prayer.displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.isDark ? p.gold : p.accent,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ..._rows(context, day, today, now, next, config),
          const SizedBox(height: 12),
          SalatCard(
            key: const ValueKey('daily-calculation-summary'),
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Calculation & time',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onEditCalculation,
                      child: const Text('Change'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _SummaryLine(label: 'Method', value: method.name),
                _SummaryLine(label: 'Fajr / Isha', value: method.fajrIshaSummary),
                _SummaryLine(
                  label: 'Asr',
                  value: config.asrMethod == AsrMethod.hanafi
                      ? 'Hanafi (later shadow)'
                      : 'Standard (Shafi’i, Maliki, Hanbali)',
                ),
                _SummaryLine(
                  label: 'High latitude',
                  value: config.highLatitudeRule.label,
                ),
                _SummaryLine(
                  label: 'Adjustments',
                  value: config.adjustments.isModified
                      ? _adjustmentsSummary(config.adjustments)
                      : 'None',
                  trailing: config.adjustments.isModified
                      ? GestureDetector(
                          onTap: onEditAdjustments,
                          child: Text(
                            'Edit',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: p.isDark ? p.gold : p.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : null,
                ),
                _SummaryLine(
                  label: 'Time zone',
                  value: timeZoneDisplayLabel(location.timeZoneId, now),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.offline_bolt_outlined, size: 14, color: p.accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Computed locally. No network connection is used.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.textMuted,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _rows(
    BuildContext context,
    PrayerDay day,
    CalendarDate today,
    DateTime now,
    NextPrayerInfo? next,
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
            dimmed: isPassed,
            adjustmentMinutes: config.adjustments.forPrayer(prayer),
          ),
        ),
      );
    }
    return rows;
  }

  static String _adjustmentsSummary(PrayerAdjustments adjustments) {
    final parts = <String>[];
    for (final prayer in Prayer.timetableOrder) {
      final value = adjustments.forPrayer(prayer);
      if (value == 0) continue;
      parts.add('${prayer.displayName} ${formatSigned(value)}');
    }
    return parts.join(', ');
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textMuted,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Monthly view

class _MonthlyTimesView extends ConsumerWidget {
  const _MonthlyTimesView({
    required this.location,
    required this.settings,
    required this.month,
    required this.currentMonth,
    required this.onMonthChanged,
    required this.onJumpToCurrent,
  });

  final SavedLocation location;
  final AppSettings settings;
  final MonthKey month;
  final MonthKey currentMonth;
  final ValueChanged<MonthKey> onMonthChanged;
  final VoidCallback onJumpToCurrent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final asyncDays = ref.watch(monthPrayerDaysProvider(month));
    final today = ref.watch(todayInLocationProvider);
    final next = ref.watch(nextPrayerProvider);
    final config = settings.calculation;
    final method = calculationMethodById(config.methodId);
    final hijriRange = const HijriCalendarService().monthRangeLabel(
      month.year,
      month.month,
      offsetDays: settings.hijriOffset,
    );
    final isCurrent = month == currentMonth;

    MonthKey shift(int delta) {
      final shifted = DateTime.utc(month.year, month.month + delta, 1);
      return MonthKey(shifted.year, shifted.month);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
          child: Row(
            children: [
              IconButton(
                key: const ValueKey('month-prev'),
                tooltip: tr('Previous month'),
                onPressed: () => onMonthChanged(shift(-1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatMonthYear(month.year, month.month),
                      key: const ValueKey('monthly-month-label'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      hijriRange,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.isDark ? p.gold : p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCurrent)
                TextButton(
                  key: const ValueKey('month-today'),
                  onPressed: onJumpToCurrent,
                  child: const Text('Today'),
                ),
              IconButton(
                key: const ValueKey('month-next'),
                tooltip: tr('Next month'),
                onPressed: () => onMonthChanged(shift(1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
          child: Text(
            '${location.fullName} · ${method.name} · '
            '${config.asrMethod == AsrMethod.hanafi ? 'Hanafi' : 'Standard'} Asr'
            '${config.adjustments.isModified ? ' · adjusted times' : ''}',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ),
        Expanded(
          child: asyncDays.when(
            loading: () => const LoadingView(
              message: 'Preparing the monthly timetable offline…',
            ),
            error: (error, _) => ErrorView(
              title: 'Could not build the monthly timetable',
              message:
                  'The offline calculation engine hit an unexpected problem. '
                  'Please try again.',
              onRetry: () => ref.invalidate(monthPrayerDaysProvider(month)),
            ),
            data: (days) => ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              children: [
                _MonthlyTable(
                  month: month,
                  days: days,
                  today: today,
                  next: next,
                  use24Hour: settings.use24Hour,
                  showSunrise: settings.showSunrise,
                  adjustments: config.adjustments,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 14, color: p.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Times are calculated for ${location.fullName} and '
                        'follow your current calculation settings. '
                        'Hours use ${settings.use24Hour ? '24-hour' : '12-hour'} '
                        'format.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthlyTable extends StatelessWidget {
  const _MonthlyTable({
    required this.month,
    required this.days,
    required this.today,
    required this.next,
    required this.use24Hour,
    required this.showSunrise,
    required this.adjustments,
  });

  final MonthKey month;
  final List<PrayerDay> days;
  final CalendarDate today;
  final NextPrayerInfo? next;
  final bool use24Hour;
  final bool showSunrise;
  final PrayerAdjustments adjustments;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final prayers = [
      for (final prayer in Prayer.timetableOrder)
        if (prayer != Prayer.sunrise || showSunrise) prayer,
    ];
    const dayWidth = 46.0;

    return SalatCard(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      borderRadius: 22,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth;
          final timeWidth = ((available - dayWidth) / prayers.length).clamp(
            46.0,
            72.0,
          );
          final totalWidth = dayWidth + timeWidth * prayers.length;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalWidth < available ? available : totalWidth,
              child: Column(
                children: [
                  // Header row
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: totalWidth < available
                              ? dayWidth + (available - totalWidth) / 2
                              : dayWidth,
                          child: Text(
                            'Day',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: p.textMuted,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        for (final prayer in prayers)
                          SizedBox(
                            width: timeWidth,
                            child: Text(
                              prayer == Prayer.sunrise
                                  ? 'Sunrise'
                                  : prayer.displayName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: next?.prayer == prayer
                                    ? (p.isDark ? p.gold : p.accent)
                                    : p.textMuted,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.divider),
                  for (final day in days)
                    _MonthlyRow(
                      day: day,
                      isToday: day.date.isSameDay(today),
                      isPast: day.date.isBefore(today),
                      next: next,
                      prayers: prayers,
                      use24Hour: use24Hour,
                      adjustments: adjustments,
                      dayWidth: dayWidth,
                      timeWidth: timeWidth,
                      leadingPad: totalWidth < available
                          ? (available - totalWidth) / 2
                          : 0,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonthlyRow extends StatelessWidget {
  const _MonthlyRow({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.next,
    required this.prayers,
    required this.use24Hour,
    required this.adjustments,
    required this.dayWidth,
    required this.timeWidth,
    required this.leadingPad,
  });

  final PrayerDay day;
  final bool isToday;
  final bool isPast;
  final NextPrayerInfo? next;
  final List<Prayer> prayers;
  final bool use24Hour;
  final PrayerAdjustments adjustments;
  final double dayWidth;
  final double timeWidth;
  final double leadingPad;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final date = day.date;
    return Container(
      key: ValueKey('monthly-row-${date.iso}'),
      padding: EdgeInsets.only(left: leadingPad),
      decoration: BoxDecoration(
        color: isToday
            ? (p.isDark
                  ? p.gold.withValues(alpha: 0.10)
                  : p.accent.withValues(alpha: 0.08))
            : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: dayWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontFamily: context.fonts.displayFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isToday
                          ? (p.isDark ? p.gold : p.accent)
                          : (isPast ? p.textSecondary : p.textPrimary),
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                  Text(
                    weekdayShortName(date.weekday),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 9.5,
                      color: p.textMuted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final prayer in prayers)
            Expanded(
              child: SizedBox(
                width: timeWidth,
                child: _cell(context, prayer),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, Prayer prayer) {
    final p = context.palette;
    final time = day.timeFor(prayer);
    final isNextCell =
        isToday && next != null && next!.prayer == prayer && !next!.isTomorrow;
    final isSunrise = prayer == Prayer.sunrise;
    final adjusted = adjustments.forPrayer(prayer) != 0;
    final color = isNextCell
        ? (p.isDark ? p.gold : p.accent)
        : isSunrise
        ? p.textMuted
        : (isPast ? p.textSecondary : p.textPrimary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          time == null ? '—' : formatClock(time, use24Hour: use24Hour),
          key: ValueKey('monthly-cell-${day.date.iso}-${prayer.key}'),
          style: TextStyle(
            fontFamily: context.fonts.displayFamily,
            fontSize: 12.5,
            fontWeight: isNextCell || isToday
                ? FontWeight.w700
                : FontWeight.w500,
            color: color,
            fontFeatures: AppTypography.tabularFigures,
            decoration: adjusted ? TextDecoration.underline : null,
            decorationColor: p.accent.withValues(alpha: 0.6),
            decorationThickness: 1.2,
          ),
        ),
      ),
    );
  }
}
