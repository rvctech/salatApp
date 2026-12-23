import '../../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/animated_entrance.dart';
import '../../../../shared/widgets/salat_card.dart';
import '../../../prayer_times/application/prayer_providers.dart';
import '../../../prayer_times/domain/prayer.dart';
import '../../../prayer_times/presentation/prayer_visuals.dart';
import '../../../settings/application/settings_providers.dart';
import '../../application/worship_providers.dart';
import '../../domain/tracker.dart';

/// Prayer Tracker: tap each of the five daily prayers as you complete it,
/// see today's progress, the last seven days and the current streak. During
/// Ramadan a Fasting Tracker card is shown too. Everything stays on device.
class TrackerTab extends ConsumerWidget {
  const TrackerTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final state = ref.watch(prayerTrackerProvider);
    final controller = ref.read(prayerTrackerProvider.notifier);
    final todayTimes = ref.watch(todayPrayerDayProvider).asData?.value;
    final use24Hour = ref.watch(use24HourProvider);

    return ListView(
      key: const ValueKey('tracker-tab-scroll'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        SalatCard(
          key: const ValueKey('prayer-tracker-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: Icons.task_alt_rounded,
                    color: p.gold,
                    background: p.gold.withValues(
                      alpha: p.isDark ? 0.15 : 0.18,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Prayer Tracker',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.streak > 0
                              ? '${state.doneCount}/5 today · ${state.streak}-day streak'
                              : '${state.doneCount}/5 today',
                          key: const ValueKey('tracker-summary'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.isComplete) ...[
                    const SizedBox(width: 8),
                    StatusPill(
                      key: const ValueKey('tracker-complete-pill'),
                      label: 'Complete',
                      background: p.primary,
                      foreground: p.onPrimary,
                      textStyle: TextStyle(
                        fontFamily: context.fonts.bodyFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.onPrimary,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Semantics(
                label: '${state.doneCount} of 5 prayers done today',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    key: const ValueKey('tracker-progress'),
                    value: state.doneCount / Prayer.salahPrayers.length,
                    minHeight: 8,
                    backgroundColor: p.surfaceAlt,
                    color: p.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              for (final prayer in Prayer.salahPrayers)
                EntranceFade(
                  index: Prayer.salahPrayers.indexOf(prayer),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _PrayerToggleRow(
                      prayer: prayer,
                      done: state.isDone(prayer),
                      timeLabel: todayTimes?.timeFor(prayer) == null
                          ? null
                          : formatClock(
                              todayTimes!.timeFor(prayer)!,
                              use24Hour: use24Hour,
                            ),
                      onTap: () => controller.toggle(prayer),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                'LAST 7 DAYS',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final day in state.lastSevenDays)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.5),
                        child: _TrackerDayCell(day: day),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Saved on this device only · a streak counts days when all 5 '
                'prayers are marked done.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.textMuted,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const _FastingSection(),
      ],
    );
  }
}

class _PrayerToggleRow extends StatelessWidget {
  const _PrayerToggleRow({
    required this.prayer,
    required this.done,
    required this.timeLabel,
    required this.onTap,
  });

  final Prayer prayer;
  final bool done;
  final String? timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: done
          ? p.gold.withValues(alpha: p.isDark ? 0.13 : 0.20)
          : p.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: done ? p.gold.withValues(alpha: 0.55) : p.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('tracker-toggle-${prayer.key}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              AnimatedContainer(
                width: 30,
                height: 30,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: done ? p.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done
                        ? p.primary
                        : p.textMuted.withValues(alpha: 0.6),
                    width: 1.6,
                  ),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: done ? p.onPrimary : Colors.transparent,
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                prayerIcon(prayer),
                size: 18,
                color: done ? (p.isDark ? p.gold : p.goldInk) : p.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prayer.displayName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: done
                            ? (p.isDark ? p.gold : p.accent)
                            : p.textPrimary,
                      ),
                    ),
                    if (timeLabel != null)
                      Text(
                        timeLabel!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (done)
                Text(
                  'Done',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.isDark ? p.gold : p.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackerDayCell extends StatelessWidget {
  const _TrackerDayCell({required this.day});

  final TrackerDay day;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final Color badgeColor;
    final Color textColor;
    if (day.complete) {
      badgeColor = p.primary;
      textColor = p.onPrimary;
    } else if (day.doneCount > 0) {
      badgeColor = p.primary.withValues(alpha: 0.22);
      textColor = p.isDark ? p.gold : p.accent;
    } else {
      badgeColor = p.surfaceAlt;
      textColor = p.textMuted;
    }
    return Semantics(
      label: '${formatMediumDate(day.date)}: ${day.doneCount} of 5 prayers',
      child: Container(
        key: ValueKey('tracker-day-${day.date.iso}'),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: day.isToday
              ? p.gold.withValues(alpha: p.isDark ? 0.12 : 0.18)
              : p.surfaceAlt.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: day.isToday ? p.gold.withValues(alpha: 0.6) : p.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              day.weekdayInitial,
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${day.doneCount}',
                style: TextStyle(
                  fontFamily: context.fonts.displayFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fasting Tracker card — only rendered while the current date is in Ramadan.
class _FastingSection extends ConsumerWidget {
  const _FastingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fasting = ref.watch(fastingTrackerProvider);
    if (!fasting.isRamadan) return const SizedBox.shrink();
    final p = context.palette;
    final theme = Theme.of(context);
    final controller = ref.read(fastingTrackerProvider.notifier);
    final range = fasting.range!;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SalatCard(
        key: const ValueKey('fasting-tracker-card'),
        padding: const EdgeInsets.all(16),
        borderColor: p.gold.withValues(alpha: 0.45),
        color: p.gold.withValues(alpha: p.isDark ? 0.08 : 0.16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(
                  icon: Icons.nights_stay_rounded,
                  color: p.gold,
                  background: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.2),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Fasting Tracker',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${fasting.keptCount}/${fasting.elapsedDays} fasts kept',
                        key: const ValueKey('fasting-summary'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  label: 'Ramadan',
                  background: p.primary,
                  foreground: p.onPrimary,
                  textStyle: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: p.onPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FastingButton(
                    key: const ValueKey('fasting-option-kept'),
                    label: 'Fasted today',
                    icon: Icons.check_circle_outline_rounded,
                    selected: fasting.isKeptToday,
                    selectedColor: p.success,
                    onTap: () => controller.setToday(FastingStatus.kept),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FastingButton(
                    key: const ValueKey('fasting-option-missed'),
                    label: 'Missed',
                    icon: Icons.remove_circle_outline_rounded,
                    selected: fasting.isMissedToday,
                    selectedColor: p.warning,
                    onTap: () => controller.setToday(FastingStatus.missed),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              'Shown during Ramadan only · ${formatMediumDate(range.start)} – '
              '${formatMediumDate(range.end)} · saved on this device only. '
              'Children, travellers, the ill and others with valid excuses are '
              'not expected to fast.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textMuted,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FastingButton extends StatelessWidget {
  const _FastingButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? selectedColor.withValues(alpha: p.isDark ? 0.22 : 0.16)
          : p.surface.withValues(alpha: p.isDark ? 0.6 : 0.75),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? selectedColor : p.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : icon,
                size: 17,
                color: selected ? selectedColor : p.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? p.textPrimary : p.textSecondary,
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
