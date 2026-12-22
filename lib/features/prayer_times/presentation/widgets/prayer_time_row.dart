import '../../../../shared/widgets/localized_text.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/prayer.dart';
import '../prayer_visuals.dart';

/// Compact informational row for Sunrise (Shuruq).
///
/// Sunrise is displayed separately from the five salah rows and is clearly
/// labelled as marking the end of the Fajr window rather than a prayer.
class SunriseInfoRow extends StatelessWidget {
  const SunriseInfoRow({
    super.key,
    required this.time,
    required this.use24Hour,
    this.adjustmentMinutes = 0,
    this.passed = false,
  });

  final tz.TZDateTime? time;
  final bool use24Hour;
  final int adjustmentMinutes;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final clock = time == null
        ? '—'
        : formatClock(time!, use24Hour: use24Hour);
    return Semantics(
      container: true,
      label:
          'Sunrise, not a prayer, $clock${passed ? ', passed' : ''}. '
          'Shuruq marks the end of the Fajr window.',
      child: Container(
        key: const ValueKey('sunrise-info-row'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: p.gold.withValues(alpha: p.isDark ? 0.08 : 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.gold.withValues(alpha: 0.24)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.wb_sunny_outlined,
              size: 18,
              color: p.gold.withValues(alpha: passed ? 0.7 : 1),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Sunrise · Shuruq',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (adjustmentMinutes != 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${formatSigned(adjustmentMinutes)} min',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    passed
                        ? 'Passed · marks the end of the Fajr window. Not a salah.'
                        : 'Marks the end of the Fajr window. Not a salah.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              clock,
              key: const ValueKey('sunrise-time'),
              style: TextStyle(
                fontFamily: context.fonts.displayFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: passed ? p.textMuted : p.textPrimary,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row in the daily prayer timetable.
///
/// Next-prayer rows are highlighted; passed rows are clearly marked; Sunrise
/// is presented as a distinct informational row (not a salah).
class PrayerTimeRow extends StatelessWidget {
  const PrayerTimeRow({
    super.key,
    required this.prayer,
    required this.time,
    required this.use24Hour,
    this.isNext = false,
    this.isPassed = false,
    this.adjustmentMinutes = 0,
    this.dimmed = false,
    this.compact = false,
  });

  final Prayer prayer;
  final tz.TZDateTime? time;
  final bool use24Hour;
  final bool isNext;
  final bool isPassed;
  final int adjustmentMinutes;

  /// Slightly muted presentation (used on the daily prayer-times screen for
  /// passed prayers, which remain fully legible).
  final bool dimmed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final isSunrise = prayer == Prayer.sunrise;

    final Color iconFg;
    final Color iconBg;
    if (isNext) {
      iconFg = p.onPrimary;
      iconBg = p.primary;
    } else if (isPassed) {
      iconFg = p.textMuted;
      iconBg = p.surfaceAlt;
    } else if (isSunrise) {
      iconFg = p.gold;
      iconBg = p.gold.withValues(alpha: p.isDark ? 0.16 : 0.14);
    } else {
      iconFg = p.accent;
      iconBg = p.accent.withValues(alpha: p.isDark ? 0.17 : 0.11);
    }

    final timeColor = isNext
        ? p.textPrimary
        : (isPassed || dimmed ? p.textMuted : p.textPrimary);
    final titleColor = isNext
        ? p.textPrimary
        : (isPassed || dimmed ? p.textSecondary : p.textPrimary);

    final String statusText;
    Color statusColor = p.textMuted;
    IconData? statusIcon;
    if (time == null) {
      statusText = 'Unavailable';
      statusColor = p.warning;
    } else if (isSunrise) {
      statusText = 'Not a prayer';
    } else if (isNext) {
      statusText = 'Next prayer';
      statusColor = p.isDark ? p.gold : p.accent;
      statusIcon = Icons.arrow_forward_rounded;
    } else if (isPassed) {
      statusText = 'Passed';
      statusIcon = Icons.check_circle_rounded;
    } else {
      statusText = 'Upcoming';
    }

    return Semantics(
      container: true,
      label:
          '${prayer.displayName}${isSunrise ? ', not a prayer' : ''} '
          '${time == null ? 'time unavailable' : formatClock(time!, use24Hour: use24Hour)}, '
          '$statusText',
      child: Container(
        key: ValueKey('prayer-row-${prayer.key}'),
        decoration: BoxDecoration(
          color: isNext ? p.nextSurface : p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isNext ? p.nextBorder : p.border,
            width: isNext ? 1.5 : 1,
          ),
          boxShadow: isNext
              ? [
                  BoxShadow(
                    color: (p.isDark ? Colors.black : p.gold).withValues(
                      alpha: p.isDark ? 0.25 : 0.14,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 13 : 14,
          vertical: compact ? 10 : 12,
        ),
        child: Row(
          children: [
            Container(
              width: compact ? 40 : 44,
              height: compact ? 40 : 44,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(prayerIcon(prayer), color: iconFg, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          prayer.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: titleColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        prayer.arabicName,
                        style: AppTypography.arabic(
                          size: 17,
                          color: isNext
                              ? (p.isDark
                                    ? p.heroAccent.withValues(alpha: 0.85)
                                    : p.goldInk.withValues(alpha: 0.75))
                              : p.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          isSunrise
                              ? 'Shuruq · not a salah'
                              : prayerSubtitle(prayer),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (adjustmentMinutes != 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${formatSigned(adjustmentMinutes)} min',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time == null
                      ? '—'
                      : formatClock(time!, use24Hour: use24Hour),
                  key: ValueKey('prayer-time-${prayer.key}'),
                  style: TextStyle(
                    fontFamily: context.fonts.displayFamily,
                    fontSize: compact ? 17 : 19,
                    fontWeight: FontWeight.w600,
                    color: timeColor,
                    height: 1.15,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (statusIcon != null) ...[
                      Icon(statusIcon, size: 12.5, color: statusColor),
                      const SizedBox(width: 3),
                    ],
                    Text(
                      statusText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontSize: 11,
                        letterSpacing: 0.1,
                        fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
