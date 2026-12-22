import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/setting_tile.dart';
import '../../../shared/widgets/state_views.dart';
import '../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../application/settings_providers.dart';
import '../domain/app_settings.dart';

/// Calendar preferences: first day of the week and the Hijri date adjustment.
class CalendarSettingsScreen extends ConsumerWidget {
  const CalendarSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final today = ref.watch(todayInLocationProvider);
    final offset = settings.hijriOffset;
    const hijri = HijriCalendarService();
    final todayHijri = hijri.hijriFor(today, offsetDays: offset);
    final baseHijri = hijri.hijriFor(today);

    return SalatSubPage(
      title: 'Calendar settings',
      subtitle: 'Hijri calendar · week start',
      child: ListView(
        key: const ValueKey('calendar-settings-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // Today's preview.
          SalatCard(
            key: const ValueKey('calendar-settings-preview'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TODAY',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.textMuted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  formatFullDate(today),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  todayHijri?.formatted ?? 'Hijri date unavailable',
                  key: const ValueKey('calendar-settings-hijri-preview'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.isDark ? p.gold : p.accent,
                  ),
                ),
                if (todayHijri != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    todayHijri.monthNameArabic,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 20,
                      height: 1.4,
                      color: p.isDark ? p.gold : p.accent,
                    ),
                  ),
                ],
                if (offset != 0 && baseHijri != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Without adjustment this date would be '
                    '${baseHijri.formatted}.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Hijri adjustment stepper.
          Text(
            'HIJRI DATE ADJUSTMENT',
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          SalatCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Shift the Umm al-Qura date between −2 and +2 days to match '
                  'local moon-sighting practice. A positive value advances the '
                  'Hijri date, so Islamic dates such as Ramadan and Eid fall '
                  'earlier on the Gregorian calendar.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StepButton(
                      key: const ValueKey('calendar-offset-minus'),
                      icon: Icons.remove_rounded,
                      tooltip: tr('One day earlier'),
                      enabled: offset > kMinHijriOffset,
                      onTap: () => controller.setHijriOffset(offset - 1),
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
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
                            key: const ValueKey('calendar-offset-value'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _StepButton(
                      key: const ValueKey('calendar-offset-plus'),
                      icon: Icons.add_rounded,
                      tooltip: tr('One day later'),
                      enabled: offset < kMaxHijriOffset,
                      onTap: () => controller.setHijriOffset(offset + 1),
                    ),
                  ],
                ),
                if (offset != 0) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      key: const ValueKey('calendar-offset-reset'),
                      onPressed: () => controller.setHijriOffset(0),
                      child: const Text('Reset to Umm al-Qura default'),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const InlineNotice(
                  key: ValueKey('calendar-umm-al-qura-disclaimer'),
                  icon: Icons.info_outline_rounded,
                  message:
                      'Umm al-Qura is a calculated calendar used in Saudi '
                      'Arabia. Local moon-sighting committees may begin months '
                      'a day earlier or later; the adjustment here is a '
                      'personal preference, not a religious ruling.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Week start.
          Text(
            'WEEK STARTS ON',
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: [
                for (var i = 0; i < WeekStartPreference.values.length; i++) ...[
                  if (i > 0) const SettingDivider(indent: 16),
                  _WeekStartTile(
                    preference: WeekStartPreference.values[i],
                    selected: settings.weekStart == WeekStartPreference.values[i],
                    onTap: () => controller.setWeekStart(
                      WeekStartPreference.values[i],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Used only for the arrangement of the calendar grid.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekStartTile extends StatelessWidget {
  const _WeekStartTile({
    required this.preference,
    required this.selected,
    required this.onTap,
  });

  final WeekStartPreference preference;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      key: ValueKey('weekstart-${preference.name}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                preference.label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 21,
              color: selected ? p.accent : p.textMuted.withValues(alpha: 0.55),
            ),
          ],
        ),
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
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 20,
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
