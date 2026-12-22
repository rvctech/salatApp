import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../application/settings_providers.dart';

/// Per-prayer minute adjustments, each in the range −30…+30 minutes.
class AdjustmentsScreen extends ConsumerWidget {
  const AdjustmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final config = ref.watch(calculationConfigProvider);
    final adjustments = config.adjustments;
    final controller = ref.read(settingsControllerProvider.notifier);

    return SalatSubPage(
      title: 'Prayer adjustments',
      subtitle: 'Fine-tune each time by up to ±${PrayerAdjustments.maxMinutes} minutes',
      actions: [
        if (adjustments.isModified)
          TextButton(
            key: const ValueKey('adjustments-reset-all'),
            onPressed: controller.resetAdjustments,
            child: const Text('Reset all'),
          ),
      ],
      child: ListView(
        key: const ValueKey('adjustments-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          InlineNotice(
            icon: Icons.info_outline_rounded,
            message:
                'Adjustments shift the calculated time for every day and are '
                'applied before reminders are scheduled. Positive values delay '
                'the time; negative values make it earlier. Use them to match '
                'your local mosque’s timetable — typical adjustments are only '
                'a few minutes.',
          ),
          const SizedBox(height: 16),
          for (final prayer in Prayer.timetableOrder)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _AdjustmentRow(
                prayer: prayer,
                minutes: adjustments.forPrayer(prayer),
                onChanged: (value) => controller.setAdjustment(prayer, value),
              ),
            ),
          const SizedBox(height: 8),
          if (adjustments.isModified) ...[
            SalatCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current adjustments',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final prayer in Prayer.timetableOrder)
                        if (adjustments.forPrayer(prayer) != 0)
                          StatusPill(
                            label:
                                '${prayer.displayName} '
                                '${formatSigned(adjustments.forPrayer(prayer))} min',
                            background: p.accent.withValues(
                              alpha: p.isDark ? 0.18 : 0.10,
                            ),
                            foreground: p.isDark ? p.gold : p.accent,
                          ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Sunrise is not a prayer, but its displayed time follows its own '
            'adjustment so the Fajr window stays consistent. All changes are '
            'applied instantly and offline.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              height: 1.45,
              letterSpacing: 0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({
    required this.prayer,
    required this.minutes,
    required this.onChanged,
  });

  final Prayer prayer;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final canDecrease = minutes > PrayerAdjustments.minMinutes;
    final canIncrease = minutes < PrayerAdjustments.maxMinutes;
    final isModified = minutes != 0;
    return SalatCard(
      key: ValueKey('adjustment-${prayer.key}'),
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
      borderColor: isModified ? p.nextBorder : p.border,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              prayer == Prayer.sunrise
                  ? Icons.wb_sunny_outlined
                  : Icons.schedule_rounded,
              size: 20,
              color: prayer == Prayer.sunrise ? p.gold : p.accent,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  prayer == Prayer.sunrise
                      ? 'Sunrise (Shuruq)'
                      : prayer.displayName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  prayer == Prayer.sunrise ? 'Not a salah' : prayer.description,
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
          const SizedBox(width: 6),
          _StepButton(
            key: ValueKey('adjustment-minus-${prayer.key}'),
            icon: Icons.remove_rounded,
            tooltip: tr('Earlier'),
            enabled: canDecrease,
            onTap: () => onChanged(minutes - 1),
          ),
          SizedBox(
            width: 62,
            child: Center(
              child: Text(
                minutes == 0 ? '0' : formatSigned(minutes),
                key: ValueKey('adjustment-value-${prayer.key}'),
                style: TextStyle(
                  fontFamily: context.fonts.displayFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isModified
                      ? (p.isDark ? p.gold : p.accent)
                      : p.textPrimary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
          ),
          _StepButton(
            key: ValueKey('adjustment-plus-${prayer.key}'),
            icon: Icons.add_rounded,
            tooltip: tr('Later'),
            enabled: canIncrease,
            onTap: () => onChanged(minutes + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? p.surfaceAlt : p.surfaceAlt.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              size: 19,
              color: enabled
                  ? p.textPrimary
                  : p.textMuted.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
