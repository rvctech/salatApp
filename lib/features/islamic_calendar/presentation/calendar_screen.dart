import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../settings/application/settings_providers.dart';
import '../domain/hijri_calendar_service.dart';

/// Islamic calendar: Gregorian month grid with Hijri day numbers, Islamic
/// occasions, and a user-adjustable Hijri date offset.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static const HijriCalendarService _hijri = HijriCalendarService();

  /// Overrides the displayed month while browsing; null follows today.
  ({int year, int month})? _visibleMonth;
  CalendarDate? _selectedDate;

  ({int year, int month}) _shownMonth(CalendarDate today) =>
      _visibleMonth ?? (year: today.year, month: today.month);

  void _shiftMonth(CalendarDate today, int delta) {
    final shown = _shownMonth(today);
    final shifted = DateTime.utc(shown.year, shown.month + delta, 1);
    setState(() => _visibleMonth = (year: shifted.year, month: shifted.month));
  }

  void _openDay(CalendarDate date, int offsetDays, CalendarDate today) {
    setState(() => _selectedDate = date);
    showDayDetailSheet(
      context,
      date: date,
      offsetDays: offsetDays,
      today: today,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final today = ref.watch(todayInLocationProvider);
    final settings = ref.watch(settingsControllerProvider);
    final offset = settings.hijriOffset;
    final weekStart = settings.weekStart.weekday;
    final shown = _shownMonth(today);
    final isCurrentMonth = shown.year == today.year && shown.month == today.month;

    final daysInMonth = DateTime.utc(shown.year, shown.month + 1, 0).day;
    final firstDate = CalendarDate(shown.year, shown.month, 1);
    final leadingBlanks = (firstDate.weekday - weekStart + 7) % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();
    final hijriRange = _hijri.monthRangeLabel(
      shown.year,
      shown.month,
      offsetDays: offset,
    );
    final events = _hijri.eventsInMonth(
      shown.year,
      shown.month,
      offsetDays: offset,
    );
    final eventsByDay = <int, List<IslamicEventOccurrence>>{};
    for (final occurrence in events) {
      eventsByDay
          .putIfAbsent(occurrence.gregorianDate.day, () => [])
          .add(occurrence);
    }
    final weekdayLabels = weekdayLabelsForGrid(weekStart);
    final weekdays = weekdaysForGrid(weekStart);
    final todayHijri = _hijri.hijriFor(today, offsetDays: offset);
    final upcoming = _hijri.upcomingEvents(
      today,
      offsetDays: offset,
      days: 420,
      limit: 4,
    );

    return SalatBackground(
      child: ListView(
        key: const ValueKey('calendar-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Islamic Calendar',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      todayHijri != null
                          ? 'Today · ${todayHijri.formatted}'
                          : 'Hijri dates from the Umm al-Qura calendar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.isDark ? p.gold : p.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('calendar-settings-button'),
                tooltip: tr('Calendar settings'),
                onPressed: () => context.push('/settings/calendar'),
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Month navigation.
          Row(
            children: [
              IconButton(
                key: const ValueKey('calendar-prev'),
                tooltip: tr('Previous month'),
                onPressed: () => _shiftMonth(today, -1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatMonthYear(shown.year, shown.month),
                      key: const ValueKey('calendar-month-label'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      hijriRange,
                      key: const ValueKey('calendar-hijri-range'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.isDark ? p.gold : p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCurrentMonth)
                TextButton(
                  key: const ValueKey('calendar-today'),
                  onPressed: () {
                    setState(() {
                      _visibleMonth = null;
                      _selectedDate = today;
                    });
                  },
                  child: const Text('Today'),
                ),
              IconButton(
                key: const ValueKey('calendar-next'),
                tooltip: tr('Next month'),
                onPressed: () => _shiftMonth(today, 1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Month grid.
          SalatCard(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          weekdayLabels[i],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: weekdays[i] == DateTime.friday
                                ? (p.isDark ? p.gold : p.accent)
                                : p.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: rowCount * 7,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 3,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - leadingBlanks + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final date = CalendarDate(shown.year, shown.month, dayNumber);
                    final hijri = _hijri.hijriFor(date, offsetDays: offset);
                    final dayEvents = eventsByDay[dayNumber] ?? const [];
                    return _CalendarDayCell(
                      date: date,
                      hijri: hijri,
                      events: dayEvents,
                      isToday: date.isSameDay(today),
                      isSelected: _selectedDate?.isSameDay(date) ?? false,
                      isFriday: date.weekday == DateTime.friday,
                      onTap: () => _openDay(date, offset, today),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Hijri adjustment control.
          SalatCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.tune_rounded, size: 19, color: p.gold),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Hijri date adjustment',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Umm al-Qura calendar · shift ±1–2 days to match '
                            'local moon sighting',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.textMuted,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StepperButton(
                      key: const ValueKey('hijri-offset-minus'),
                      icon: Icons.remove_rounded,
                      tooltip: tr('One day earlier'),
                      onTap: offset <= kMinHijriOffset
                          ? null
                          : () => ref
                                .read(settingsControllerProvider.notifier)
                                .setHijriOffset(offset - 1),
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            offset == 0
                                ? 'No adjustment (0 days)'
                                : '${formatSigned(offset)} ${offset.abs() == 1 ? 'day' : 'days'}',
                            key: const ValueKey('hijri-offset-value'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 13.5,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _StepperButton(
                      key: const ValueKey('hijri-offset-plus'),
                      icon: Icons.add_rounded,
                      tooltip: tr('One day later'),
                      onTap: offset >= kMaxHijriOffset
                          ? null
                          : () => ref
                                .read(settingsControllerProvider.notifier)
                                .setHijriOffset(offset + 1),
                    ),
                    if (offset != 0) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        key: const ValueKey('hijri-offset-reset'),
                        onPressed: () => ref
                            .read(settingsControllerProvider.notifier)
                            .setHijriOffset(0),
                        child: const Text('Reset'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'A positive adjustment advances the displayed Hijri date and '
                  'moves Islamic dates such as Ramadan and Eid earlier on the '
                  'Gregorian calendar.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 11.5,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Occasions in the displayed Gregorian month.
          SectionHeader(
            title: 'Islamic dates in ${monthName(shown.month)}',
            subtitle: 'Tap an occasion to see its full date',
          ),
          if (events.isEmpty)
            SalatCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No highlighted Islamic dates fall in this Gregorian month. '
                'Use the arrows above to browse other months, or check the '
                'upcoming dates below.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.textSecondary,
                  height: 1.45,
                ),
              ),
            )
          else
            for (final occurrence in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _EventCard(
                  occurrence: occurrence,
                  onTap: () => _openDay(occurrence.gregorianDate, offset, today),
                ),
              ),
          const SizedBox(height: 18),
          // Upcoming occasions from today.
          const SectionHeader(
            title: 'Coming up next',
            subtitle: 'Upcoming Islamic dates from today',
          ),
          for (final occurrence in upcoming)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _UpcomingEventTile(
                occurrence: occurrence,
                today: today,
                onTap: () => _openDay(occurrence.gregorianDate, offset, today),
              ),
            ),
          const SizedBox(height: 12),
          const InlineNotice(
            key: ValueKey('calendar-disclaimer'),
            icon: Icons.info_outline_rounded,
            message:
                'Hijri dates follow the Umm al-Qura calendar with your '
                'adjustment applied. Local moon-sighting practice may differ by '
                'a day or more — these dates are calendar estimates, not a '
                'declaration of moon sighting.',
          ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.hijri,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.isFriday,
    required this.onTap,
  });

  final CalendarDate date;
  final HijriDate? hijri;
  final List<IslamicEventOccurrence> events;
  final bool isToday;
  final bool isSelected;
  final bool isFriday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasEvent = events.isNotEmpty;
    final Color background;
    final Color borderColor;
    final Color dayColor;
    final Color hijriColor;

    if (isToday) {
      background = p.primary;
      borderColor = p.primary;
      dayColor = p.onPrimary;
      hijriColor = p.onPrimary.withValues(alpha: 0.82);
    } else if (isSelected) {
      background = p.surfaceAlt;
      borderColor = p.accent;
      dayColor = p.textPrimary;
      hijriColor = p.textMuted;
    } else if (hasEvent) {
      background = p.gold.withValues(alpha: p.isDark ? 0.12 : 0.16);
      borderColor = p.gold.withValues(alpha: 0.45);
      dayColor = p.textPrimary;
      hijriColor = p.isDark ? p.gold : p.goldInk;
    } else {
      background = Colors.transparent;
      borderColor = Colors.transparent;
      dayColor = isFriday ? (p.isDark ? p.gold : p.accent) : p.textPrimary;
      hijriColor = p.textMuted;
    }

    final semanticsLabel = [
      formatFullDate(date),
      if (hijri != null) hijri!.formatted,
      if (isToday) 'Today',
      for (final event in events) event.event.title,
    ].join(', ');

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: borderColor, width: isSelected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('calendar-day-${date.iso}'),
          onTap: onTap,
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontFamily: context.fonts.displayFamily,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: dayColor,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hijri == null ? '—' : '${hijri!.day}',
                      style: TextStyle(
                        fontFamily: context.fonts.bodyFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                        color: hijriColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasEvent)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isToday ? p.onPrimary : p.gold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? p.surfaceAlt : p.surfaceAlt.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled ? p.textPrimary : p.textMuted.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.occurrence, required this.onTap});

  final IslamicEventOccurrence occurrence;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final event = occurrence.event;
    final date = occurrence.gregorianDate;
    return SalatCard(
      key: ValueKey('event-card-${event.id}-${date.iso}'),
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      borderColor: event.isPrimary
          ? p.gold.withValues(alpha: 0.55)
          : p.border,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.gold.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontFamily: context.fonts.displayFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                    color: p.isDark ? p.goldSoft : p.goldInk,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  monthShortName(date.month).toUpperCase(),
                  style: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: p.isDark ? p.gold : p.goldInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  weekdayShortName(date.weekday),
                  style: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: (p.isDark ? p.gold : p.goldInk).withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    if (event.isPrimary)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: StatusPill(
                          label: 'Major',
                          background: p.goldSoft,
                          foreground: p.goldInk,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          textStyle: TextStyle(
                            fontFamily: context.fonts.bodyFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: p.goldInk,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  event.arabicTitle,
                  textDirection: TextDirection.rtl,
                  style: AppTypography.arabic(
                    size: 18,
                    color: p.isDark ? p.gold : p.accent,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${occurrence.hijriDate.day} ${occurrence.hijriDate.monthName} '
                  '${occurrence.hijriDate.year} AH',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.isDark ? p.gold : p.accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingEventTile extends StatelessWidget {
  const _UpcomingEventTile({
    required this.occurrence,
    required this.today,
    required this.onTap,
  });

  final IslamicEventOccurrence occurrence;
  final CalendarDate today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final event = occurrence.event;
    final daysAway = occurrence.gregorianDate.differenceInDays(today);
    final when = daysAway <= 0
        ? 'Today'
        : daysAway == 1
        ? 'Tomorrow'
        : 'In $daysAway days';
    return SalatCard(
      key: ValueKey('upcoming-event-${event.id}-${occurrence.gregorianDate.iso}'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      borderRadius: 18,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              event.isPrimary
                  ? Icons.star_rounded
                  : Icons.event_rounded,
              size: 19,
              color: p.isDark ? p.gold : p.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatMediumDate(occurrence.gregorianDate)} · '
                  '${occurrence.hijriDate.day} ${occurrence.hijriDate.monthName} '
                  '${occurrence.hijriDate.year} AH',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(
            label: when,
            background: p.goldSoft,
            foreground: p.goldInk,
            textStyle: TextStyle(
              fontFamily: context.fonts.bodyFamily,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: p.goldInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet with the full Gregorian/Hijri date and any Islamic occasion.
Future<void> showDayDetailSheet(
  BuildContext context, {
  required CalendarDate date,
  required int offsetDays,
  required CalendarDate today,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _DayDetailSheet(
      date: date,
      offsetDays: offsetDays,
      today: today,
    ),
  );
}

class _DayDetailSheet extends StatelessWidget {
  const _DayDetailSheet({
    required this.date,
    required this.offsetDays,
    required this.today,
  });

  final CalendarDate date;
  final int offsetDays;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    const service = HijriCalendarService();
    final p = context.palette;
    final theme = Theme.of(context);
    final hijri = service.hijriFor(date, offsetDays: offsetDays);
    final events = service.eventsOn(date, offsetDays: offsetDays);
    final isToday = date.isSameDay(today);
    final offsetLabel = offsetDays == 0
        ? 'Umm al-Qura'
        : 'Umm al-Qura ${formatSigned(offsetDays)} ${offsetDays.abs() == 1 ? 'day' : 'days'}';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            key: const ValueKey('calendar-day-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 62,
                    height: 66,
                    decoration: BoxDecoration(
                      color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.gold.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            fontFamily: context.fonts.displayFamily,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                            color: p.isDark ? p.goldSoft : p.goldInk,
                          ),
                        ),
                        Text(
                          monthShortName(date.month).toUpperCase(),
                          style: TextStyle(
                            fontFamily: context.fonts.bodyFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: p.isDark ? p.gold : p.goldInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                formatFullDate(date),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isToday) ...[
                              const SizedBox(width: 8),
                              const StatusPill(label: 'Today'),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hijri?.formatted ?? 'Hijri date unavailable',
                          key: const ValueKey('day-sheet-hijri'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.isDark ? p.gold : p.accent,
                          ),
                        ),
                        if (hijri != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${hijri.day} ${hijri.monthNameArabic} ${hijri.year} هـ',
                            textDirection: TextDirection.rtl,
                            style: AppTypography.arabic(
                              size: 19,
                              color: p.isDark ? p.gold : p.accent,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (events.isEmpty)
                SalatCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 18,
                  child: Text(
                    'No highlighted Islamic occasion falls on this date.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                )
              else
                for (final occurrence in events) ...[
                  SalatCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 18,
                    borderColor: p.gold.withValues(alpha: 0.45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          occurrence.event.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          occurrence.event.arabicTitle,
                          textDirection: TextDirection.rtl,
                          style: AppTypography.arabic(
                            size: 20,
                            color: p.isDark ? p.gold : p.accent,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          occurrence.event.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 4),
              Text(
                'Hijri date shown using $offsetLabel. Local moon-sighting '
                'practice may differ by a day; this is a calendar estimate, '
                'not a declaration of moon sighting.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textMuted,
                  height: 1.45,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
