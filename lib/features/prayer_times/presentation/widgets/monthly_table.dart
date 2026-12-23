import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/localized_text.dart';
import '../../../../shared/widgets/salat_card.dart';
import '../../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../../prayer_times/domain/next_prayer.dart';
import '../../../prayer_times/domain/prayer.dart';
import '../../../prayer_times/domain/prayer_calculation.dart';
import '../../../prayer_times/domain/prayer_day.dart';
import '../prayer_visuals.dart';

const double _rowHeight = 52;
const double _headerHeight = 54;

/// Monthly prayer-times table.
///
/// Spreadsheet layout: a shaded header row on top, a frozen Day/Hijri stub
/// column on the left (it stays visible while the time columns scroll
/// sideways), vertical gridlines between every column and horizontal rules
/// between rows. The header is pinned above the vertically scrolling body;
/// the stub column's vertical scroll and the header/body horizontal scrolls
/// are kept in sync. On typical phones the table fits without horizontal
/// scrolling; on narrow screens or at large text sizes the time columns
/// scroll instead of shrinking text.
///
/// Layout contract: the header row and every day row use the *same* fixed
/// column widths, passed down explicitly, so columns always line up.
class MonthlyTable extends StatefulWidget {
  const MonthlyTable({
    super.key,
    required this.days,
    required this.todayDate,
    required this.next,
    required this.use24Hour,
    required this.showSunrise,
    required this.adjustments,
    required this.hijriOffset,
    required this.footerText,
  });

  final List<PrayerDay> days;
  final CalendarDate todayDate;
  final NextPrayerInfo? next;
  final bool use24Hour;
  final bool showSunrise;
  final PrayerAdjustments adjustments;
  final int hijriOffset;
  final String footerText;

  @override
  State<MonthlyTable> createState() => _MonthlyTableState();
}

class _MonthlyTableState extends State<MonthlyTable> {
  final ScrollController _vertical = ScrollController();
  final ScrollController _stubVertical = ScrollController();
  final ScrollController _headerHorizontal = ScrollController();
  final ScrollController _bodyHorizontal = ScrollController();
  bool _syncingHorizontal = false;
  bool _syncingVertical = false;

  @override
  void initState() {
    super.initState();
    _headerHorizontal.addListener(() => _syncHorizontal(_bodyHorizontal));
    _bodyHorizontal.addListener(() => _syncHorizontal(_headerHorizontal));
    _vertical.addListener(() => _syncVertical(_stubVertical));
    _stubVertical.addListener(() => _syncVertical(_vertical));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_vertical.hasClients) return;
      final today = widget.todayDate;
      final index = widget.days.indexWhere((day) => day.date.isSameDay(today));
      if (index > 0) {
        final target = index * _rowHeight - _rowHeight;
        _vertical.jumpTo(
          target.clamp(0.0, _vertical.position.maxScrollExtent),
        );
      }
    });
  }

  void _syncHorizontal(ScrollController target) {
    if (_syncingHorizontal) return;
    final source = identical(target, _headerHorizontal)
        ? _bodyHorizontal
        : _headerHorizontal;
    if (!source.hasClients || !target.hasClients) return;
    _syncingHorizontal = true;
    target.jumpTo(source.offset.clamp(0.0, target.position.maxScrollExtent));
    _syncingHorizontal = false;
  }

  void _syncVertical(ScrollController target) {
    if (_syncingVertical) return;
    final source = identical(target, _stubVertical)
        ? _vertical
        : _stubVertical;
    if (!source.hasClients || !target.hasClients) return;
    _syncingVertical = true;
    target.jumpTo(source.offset.clamp(0.0, target.position.maxScrollExtent));
    _syncingVertical = false;
  }

  @override
  void dispose() {
    _vertical.dispose();
    _stubVertical.dispose();
    _headerHorizontal.dispose();
    _bodyHorizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final prayers = [
      for (final prayer in Prayer.timetableOrder)
        if (prayer != Prayer.sunrise || widget.showSunrise) prayer,
    ];
    final today = widget.todayDate;
    final headerBg = p.surfaceAlt.withValues(alpha: 0.65);

    return SalatCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.lg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final dayCol = 60.0 * scale.clamp(1.0, 1.6);
          final minTimeCol =
              (widget.use24Hour ? 50.0 : 56.0) * scale.clamp(1.0, 1.4);
          // The stub column (with its 1px right border) is fixed; the time
          // columns share whatever width remains and scroll if needed.
          final timesAvailable = constraints.maxWidth - dayCol - 1;
          final timeCol = (timesAvailable / prayers.length).clamp(
            minTimeCol,
            72.0,
          );
          final totalTimes = timeCol * prayers.length;
          final leading = totalTimes < timesAvailable
              ? (timesAvailable - totalTimes) / 2
              : 0.0;
          final scrollWidth = leading + totalTimes < timesAvailable
              ? timesAvailable
              : leading + totalTimes;

          Widget timesFrame(
            ScrollController controller,
            Widget child, {
            bool expanded = false,
          }) {
            final content = SingleChildScrollView(
              controller: controller,
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: scrollWidth, child: child),
            );
            return expanded ? Expanded(child: content) : content;
          }

          Color? rowColor(int index, bool isToday) {
            if (isToday) {
              return p.isDark
                  ? p.gold.withValues(alpha: 0.10)
                  : p.accent.withValues(alpha: 0.08);
            }
            return index.isEven ? p.surfaceAlt.withValues(alpha: 0.35) : null;
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Frozen Day/Hijri stub column.
                    SizedBox(
                      width: dayCol,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(color: p.border, width: 1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: _headerHeight,
                              color: headerBg,
                              alignment: Alignment.center,
                              child: const _DayHeaderCell(),
                            ),
                            Expanded(
                              child: ListView.builder(
                                controller: _stubVertical,
                                itemExtent: _rowHeight,
                                itemCount: widget.days.length,
                                itemBuilder: (context, index) {
                                  final day = widget.days[index];
                                  final isToday = day.date.isSameDay(today);
                                  return _DayStubCell(
                                    day: day,
                                    isToday: isToday,
                                    isPast: day.date.isBefore(today),
                                    isFriday:
                                        day.date.weekday == DateTime.friday,
                                    hijriOffset: widget.hijriOffset,
                                    color: rowColor(index, isToday),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Scrollable time columns with pinned header.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: _headerHeight,
                            color: headerBg,
                            child: timesFrame(
                              _headerHorizontal,
                              Row(
                                children: [
                                  if (leading > 0) SizedBox(width: leading),
                                  for (final prayer in prayers)
                                    SizedBox(
                                      width: timeCol,
                                      height: _headerHeight,
                                      child: _HeaderCell(
                                        prayer: prayer,
                                        isNext:
                                            widget.next?.prayer == prayer &&
                                            !(widget.next?.isTomorrow ??
                                                false),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          timesFrame(
                            _bodyHorizontal,
                            LayoutBuilder(
                              builder: (context, bodyConstraints) =>
                                  ListView.builder(
                                    controller: _vertical,
                                    itemExtent: _rowHeight,
                                    itemCount: widget.days.length,
                                    itemBuilder: (context, index) {
                                      final day = widget.days[index];
                                      final isToday = day.date.isSameDay(today);
                                      return _TimesRow(
                                        day: day,
                                        isToday: isToday,
                                        isPast: day.date.isBefore(today),
                                        next: widget.next,
                                        prayers: prayers,
                                        use24Hour: widget.use24Hour,
                                        adjustments: widget.adjustments,
                                        timeCol: timeCol,
                                        leading: leading,
                                        color: rowColor(index, isToday),
                                      );
                                    },
                                  ),
                            ),
                            expanded: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.divider),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: p.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.footerText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayHeaderCell extends StatelessWidget {
  const _DayHeaderCell();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Day',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: p.textMuted,
          ),
        ),
        Text(
          'Hijri',
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: p.textMuted,
          ),
        ),
      ],
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({required this.prayer, required this.isNext});

  final Prayer prayer;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = isNext ? (p.isDark ? p.gold : p.accent) : p.textMuted;
    return Semantics(
      label: prayer == Prayer.sunrise
          ? 'Sunrise, not a prayer'
          : prayer.displayName,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: p.divider.withValues(alpha: 0.7)),
            bottom: BorderSide(color: p.border, width: 1.5),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(prayerIcon(prayer), size: 15, color: color),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                prayer == Prayer.sunrise ? 'Sunrise' : prayer.displayName,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One cell of the frozen stub column: Gregorian day, weekday and Hijri day.
class _DayStubCell extends StatelessWidget {
  const _DayStubCell({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.isFriday,
    required this.hijriOffset,
    required this.color,
  });

  final PrayerDay day;
  final bool isToday;
  final bool isPast;
  final bool isFriday;
  final int hijriOffset;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final date = day.date;
    final hijri = const HijriCalendarService().hijriFor(
      date,
      offsetDays: hijriOffset,
    );
    final hijriLabel = hijri == null
        ? ''
        : ' · ${hijri.day} ${hijri.monthName.substring(0, 3)}';
    final accent = p.isDark ? p.gold : p.accent;
    return Semantics(
      container: true,
      label:
          '${weekdayName(date.weekday)}, ${date.day} ${monthName(date.month)}'
          '${hijri == null ? '' : ', ${hijri.formatted}'}'
          '${isToday ? ', today' : ''}',
      child: Container(
        key: ValueKey('monthly-day-${date.iso}'),
        height: _rowHeight,
        decoration: BoxDecoration(
          color: color,
          border: Border(
            bottom: BorderSide(color: p.divider.withValues(alpha: 0.6)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: _rowHeight,
              color: isToday ? accent : Colors.transparent,
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontFamily: context.fonts.displayFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: isToday
                              ? accent
                              : (isPast ? p.textSecondary : p.textPrimary),
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      Text(
                        '${weekdayShortName(date.weekday)}$hijriLabel',
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          fontWeight: isFriday
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isFriday ? accent : p.textMuted,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The time cells of one day row (the stub column is separate and frozen).
class _TimesRow extends StatelessWidget {
  const _TimesRow({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.next,
    required this.prayers,
    required this.use24Hour,
    required this.adjustments,
    required this.timeCol,
    required this.leading,
    required this.color,
  });

  final PrayerDay day;
  final bool isToday;
  final bool isPast;
  final NextPrayerInfo? next;
  final List<Prayer> prayers;
  final bool use24Hour;
  final PrayerAdjustments adjustments;
  final double timeCol;
  final double leading;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final date = day.date;
    return Container(
      key: ValueKey('monthly-row-${date.iso}'),
      height: _rowHeight,
      decoration: BoxDecoration(
        color: color,
        border: Border(
          bottom: BorderSide(color: p.divider.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        children: [
          if (leading > 0) SizedBox(width: leading),
          for (final prayer in prayers)
            SizedBox(
              width: timeCol,
              height: _rowHeight,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(
                      color: p.divider.withValues(alpha: 0.6),
                    ),
                  ),
                ),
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
        isToday &&
        next != null &&
        next!.prayer == prayer &&
        !next!.isTomorrow;
    final isSunrise = prayer == Prayer.sunrise;
    final adjusted = adjustments.forPrayer(prayer) != 0;
    final color = isNextCell
        ? (p.isDark ? p.gold : p.accent)
        : isSunrise
        ? p.textMuted
        : (isPast ? p.textSecondary : p.textPrimary);
    final text = Text(
      time == null ? '—' : formatClock(time, use24Hour: use24Hour),
      key: ValueKey('monthly-cell-${day.date.iso}-${prayer.key}'),
      maxLines: 1,
      style: TextStyle(
        fontFamily: context.fonts.displayFamily,
        fontSize: timeCol >= 60 ? 13 : 12,
        fontWeight: isNextCell || isToday ? FontWeight.w700 : FontWeight.w600,
        color: color,
        fontFeatures: AppTypography.tabularFigures,
      ),
    );
    return Semantics(
      container: true,
      label:
          '${day.date.day} ${prayer.displayName}, '
          '${time == null ? 'unavailable' : formatClock(time, use24Hour: use24Hour)}'
          '${adjusted ? ', adjusted' : ''}${isNextCell ? ', next prayer' : ''}',
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: isNextCell
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (p.isDark ? p.gold : p.accent).withValues(
                          alpha: p.isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: text,
                    )
                  : text,
            ),
            const SizedBox(height: 3),
            if (adjusted)
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: p.accent,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(width: 4, height: 4),
          ],
        ),
      ),
    );
  }
}
