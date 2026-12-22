import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/calculation_method.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../application/settings_providers.dart';

/// Calculation method picker with descriptions for all supported conventions.
class CalculationSettingsScreen extends ConsumerWidget {
  const CalculationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final config = settings.calculation;
    final location = settings.activeLocation;
    final now = ref.watch(nowProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return SalatSubPage(
      title: 'Calculation method',
      subtitle: '${kCalculationMethods.length} conventions · all computed offline',
      child: ListView(
        key: const ValueKey('calculation-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          InlineNotice(
            key: const ValueKey('calculation-location-note'),
            icon: Icons.location_on_outlined,
            message:
                'Times are calculated for ${location.fullName}. Changing the '
                'method updates today’s timetable and every reminder '
                'immediately — no internet is needed.',
          ),
          const SizedBox(height: 12),
          InlineNotice(
            key: const ValueKey('calculation-kenya-note'),
            icon: Icons.flag_outlined,
            color: p.gold,
            title: 'Provisional default for Kenya',
            message:
                'Muslim World League (18° / 17°) is the starting default for '
                'the Kenya launch. Local mosques may follow Karachi (18° / '
                '18°) or another convention — pick whichever matches your '
                'community.',
          ),
          const SizedBox(height: 18),
          for (final method in kCalculationMethods)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _MethodCard(
                method: method,
                selected: method.id == config.methodId,
                isDefault: method.id == kDefaultCalculationMethodId,
                onTap: () => controller.setCalculationMethod(method.id),
              ),
            ),
          const SizedBox(height: 10),
          // Asr and high-latitude shortcuts so everything calculation-related
          // is reachable from one place.
          SectionHeader(
            title: 'Related settings',
            subtitle: 'Used together with the calculation method',
          ),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: [
                _SummaryTile(
                  icon: Icons.wb_cloudy_outlined,
                  title: 'Asr juristic method',
                  value: config.asrMethod.label,
                  onTap: () => _pickAsr(context, controller, config.asrMethod),
                ),
                const Divider(height: 1, indent: 64),
                _SummaryTile(
                  icon: Icons.public_rounded,
                  title: 'High-latitude rule',
                  value: config.highLatitudeRule.label,
                  onTap: () => _pickHighLatitude(
                    context,
                    controller,
                    config.highLatitudeRule,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Current local time: ${now.hour.toString().padLeft(2, '0')}:'
            '${now.minute.toString().padLeft(2, '0')} on this device. '
            'Calculation happens entirely on-device using the bundled open '
            'source engine; your location and settings never leave the phone.',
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

  Future<void> _pickAsr(
    BuildContext context,
    SettingsController controller,
    AsrMethod current,
  ) async {
    final chosen = await showModalBottomSheet<AsrMethod>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Asr juristic method',
                style: Theme.of(sheetContext).textTheme.headlineSmall
                    ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final method in AsrMethod.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    key: ValueKey('calc-asr-${method.name}'),
                    selected: method == current,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: method == current
                            ? sheetContext.palette.nextBorder
                            : sheetContext.palette.border,
                      ),
                    ),
                    title: Text(method.label),
                    subtitle: Text(
                      method == AsrMethod.hanafi
                          ? 'Later Asr — shadow twice the object’s length'
                          : 'Earlier Asr — shadow equals the object’s length',
                    ),
                    trailing: method == current
                        ? const Icon(Icons.check_circle_rounded)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(method),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) controller.setAsrMethod(chosen);
  }

  Future<void> _pickHighLatitude(
    BuildContext context,
    SettingsController controller,
    HighLatitudeRuleOption current,
  ) async {
    final chosen = await showModalBottomSheet<HighLatitudeRuleOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'High-latitude rule',
                style: Theme.of(sheetContext).textTheme.headlineSmall
                    ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Only matters when the sun never reaches the Fajr or Isha '
                'twilight angle. Rarely needed near the equator.',
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                  color: sheetContext.palette.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final rule in HighLatitudeRuleOption.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            key: ValueKey('calc-highlat-${rule.name}'),
                            selected: rule == current,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: rule == current
                                    ? sheetContext.palette.nextBorder
                                    : sheetContext.palette.border,
                              ),
                            ),
                            title: Text(rule.label),
                            subtitle: Text(rule.description),
                            trailing: rule == current
                                ? const Icon(Icons.check_circle_rounded)
                                : null,
                            onTap: () =>
                                Navigator.of(sheetContext).pop(rule),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) controller.setHighLatitudeRule(chosen);
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.method,
    required this.selected,
    required this.isDefault,
    required this.onTap,
  });

  final CalculationMethodOption method;
  final bool selected;
  final bool isDefault;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatCard(
      key: ValueKey('method-${method.id}'),
      onTap: onTap,
      borderRadius: 20,
      borderColor: selected ? p.nextBorder : p.border,
      color: selected ? p.nextSurface : p.surface,
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            method.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        if (isDefault) ...[
                          const SizedBox(width: 7),
                          StatusPill(
                            label: 'Default',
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
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      method.organization,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? p.accent : p.textMuted.withValues(alpha: 0.55),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.09),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              method.fajrIshaSummary,
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.isDark ? p.gold : p.accent,
                fontWeight: FontWeight.w700,
                fontSize: 11,
                letterSpacing: 0.1,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            method.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textSecondary,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: p.accent),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 21, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
