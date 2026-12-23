import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/share_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/setting_tile.dart';
import '../../../shared/widgets/state_views.dart';
import '../../notifications/application/notification_scheduler.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/calculation_method.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/domain/prayer_calculation.dart';
import '../../prayer_times/domain/timetable_share.dart';
import '../application/settings_providers.dart';
import '../domain/app_settings.dart';

/// Human summary of non-zero per-prayer adjustments.
String adjustmentsSummary(PrayerAdjustments adjustments) {
  if (!adjustments.isModified) return 'None';
  final parts = <String>[];
  for (final prayer in Prayer.timetableOrder) {
    final value = adjustments.forPrayer(prayer);
    if (value == 0) continue;
    parts.add('${prayer.displayName} ${formatSigned(value)}');
  }
  return parts.join(', ');
}

/// Settings hub: location, calculation, notifications, appearance, calendar
/// and about sections.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleReminders(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    if (settings.notificationsEnabled) {
      controller.setNotificationsEnabled(false);
      return;
    }
    final scheduler = ref.read(notificationSchedulerProvider);
    final granted = await scheduler.requestPermissionAndEnable();
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Notifications are blocked. Allow them for Salat in system '
              'settings to turn on reminders.',
            ),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => scheduler.openSystemSettings(),
            ),
          ),
        );
    }
  }

  Future<void> _pickTimeFormat(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final choice = await showOptionSheet<TimeFormatPreference>(
      context: context,
      title: 'Time format',
      selected: settings.timeFormat,
      options: const [
        OptionSheetItem(
          value: TimeFormatPreference.twelveHour,
          label: '12-hour',
          subtitle: 'Example: 5:12 AM',
          icon: Icons.schedule_rounded,
          keyName: 'timeformat-12',
        ),
        OptionSheetItem(
          value: TimeFormatPreference.twentyFourHour,
          label: '24-hour',
          subtitle: 'Example: 05:12',
          icon: Icons.timer_outlined,
          keyName: 'timeformat-24',
        ),
      ],
    );
    if (choice != null) {
      ref.read(settingsControllerProvider.notifier).setTimeFormat(choice);
    }
  }

  Future<void> _pickAsrMethod(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final choice = await showOptionSheet<AsrMethod>(
      context: context,
      title: 'Asr juristic method',
      subtitle:
          'Asr begins when an object’s shadow equals its own length plus the '
          'noon shadow (Standard), or twice its length plus the noon shadow '
          '(Hanafi).',
      selected: settings.calculation.asrMethod,
      options: const [
        OptionSheetItem(
          value: AsrMethod.standard,
          label: 'Standard (Shafi’i, Maliki, Hanbali)',
          subtitle: 'Earlier Asr time — used by most communities',
          icon: Icons.wb_cloudy_outlined,
          keyName: 'asr-standard',
        ),
        OptionSheetItem(
          value: AsrMethod.hanafi,
          label: 'Hanafi',
          subtitle: 'Later Asr time — shadow is twice the object’s length',
          icon: Icons.wb_cloudy_rounded,
          keyName: 'asr-hanafi',
        ),
      ],
    );
    if (choice != null) {
      ref.read(settingsControllerProvider.notifier).setAsrMethod(choice);
    }
  }

  Future<void> _pickHighLatitude(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final choice = await showOptionSheet<HighLatitudeRuleOption>(
      context: context,
      title: 'High-latitude rule',
      subtitle:
          'At high latitudes the sun may not reach the twilight angle for Fajr '
          'or Isha. This rule decides how those times are estimated. It rarely '
          'applies near the equator.',
      selected: settings.calculation.highLatitudeRule,
      options: [
        for (final rule in HighLatitudeRuleOption.values)
          OptionSheetItem(
            value: rule,
            label: rule.label,
            subtitle: rule.description,
            icon: Icons.public_rounded,
            keyName: 'highlat-${rule.name}',
          ),
      ],
    );
    if (choice != null) {
      ref.read(settingsControllerProvider.notifier).setHighLatitudeRule(choice);
    }
  }

  Future<void> _pickHijriOffset(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final choice = await showOptionSheet<int>(
      context: context,
      title: 'Hijri date adjustment',
      subtitle:
          'Adjusts the displayed Hijri date to match local moon sighting. A '
          'positive value advances the Hijri date (and moves Islamic dates '
          'earlier on the Gregorian calendar).',
      selected: settings.hijriOffset,
      options: const [
        OptionSheetItem(
          value: -2,
          label: '−2 days',
          subtitle: 'Displayed Hijri date two days earlier',
          keyName: 'hijri--2',
        ),
        OptionSheetItem(
          value: -1,
          label: '−1 day',
          subtitle: 'Displayed Hijri date one day earlier',
          keyName: 'hijri--1',
        ),
        OptionSheetItem(
          value: 0,
          label: 'No adjustment',
          subtitle: 'Default Umm al-Qura date',
          keyName: 'hijri-0',
        ),
        OptionSheetItem(
          value: 1,
          label: '+1 day',
          subtitle: 'Displayed Hijri date one day later',
          keyName: 'hijri-1',
        ),
        OptionSheetItem(
          value: 2,
          label: '+2 days',
          subtitle: 'Displayed Hijri date two days later',
          keyName: 'hijri-2',
        ),
      ],
    );
    if (choice != null) {
      ref.read(settingsControllerProvider.notifier).setHijriOffset(choice);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final location = settings.activeLocation;
    final now = ref.watch(nowProvider);
    final online = ref.watch(onlineStatusProvider).asData?.value ?? true;
    final version =
        ref.watch(appVersionProvider).asData?.value ?? kAppVersionFallback;
    final config = settings.calculation;
    final method = calculationMethodById(config.methodId);
    final zoneLabel = timeZoneDisplayLabel(location.timeZoneId, now);

    return SalatBackground(
      child: ListView(
        key: const ValueKey('settings-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settings',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Everything is stored on this device',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (!online) ...[
            const InlineNotice(
              key: ValueKey('settings-offline-notice'),
              icon: Icons.cloud_off_rounded,
              title: 'You’re offline',
              message:
                  'Salat works fully without internet. Prayer times, city '
                  'search, the Qibla bearing and the calendar are all on your '
                  'device.',
            ),
            const SizedBox(height: 16),
          ],
          _SettingsGroup(
            title: 'At a glance',
            children: [
              SettingTile(
                icon: Icons.location_on_rounded,
                iconColor: p.gold,
                title: 'Location · ${location.fullName}',
                subtitle: zoneLabel,
                onTap: () => context.push('/settings/location'),
              ),
              SettingTile(
                icon: Icons.calculate_outlined,
                title: 'Method · ${method.name}',
                subtitle:
                    '${config.asrMethod.label} · ${method.fajrIshaSummary}',
                onTap: () => context.push('/settings/calculation'),
              ),
              SettingTile(
                icon: Icons.notifications_active_outlined,
                title: settings.notificationsEnabled
                    ? 'Reminders on'
                    : 'Reminders off',
                subtitle: settings.notificationsEnabled
                    ? 'Tap to turn reminders off'
                    : 'Tap to turn reminders on',
                showChevron: false,
                onTap: () => _toggleReminders(context, ref),
                trailing: Switch(
                  key: const ValueKey('settings-summary-reminders-switch'),
                  value: settings.notificationsEnabled,
                  onChanged: (_) => _toggleReminders(context, ref),
                ),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Location',
            children: [
              SettingTile(
                key: const ValueKey('settings-location-tile'),
                icon: Icons.location_on_rounded,
                iconColor: p.gold,
                title: location.fullName,
                subtitle:
                    '${location.source.label} · $zoneLabel'
                    '${location.source == LocationSource.device ? ' · GPS' : ''}',
                onTap: () => context.push('/settings/location'),
              ),
              SettingTile(
                icon: Icons.bookmarks_outlined,
                title: 'Saved locations',
                subtitle: settings.savedLocations.isEmpty
                    ? 'No saved locations yet — add cities for quick switching'
                    : '${settings.savedLocations.length} saved · '
                          '${settings.savedLocations.take(2).map((l) => l.displayName).join(', ')}'
                          '${settings.savedLocations.length > 2 ? '…' : ''}',
                onTap: () => context.push('/settings/location'),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Prayer calculation',
            children: [
              SettingTile(
                key: const ValueKey('settings-method-tile'),
                icon: Icons.calculate_outlined,
                title: 'Calculation method',
                subtitle: '${method.name} · ${method.fajrIshaSummary}',
                onTap: () => context.push('/settings/calculation'),
              ),
              SettingTile(
                key: const ValueKey('settings-asr-tile'),
                icon: Icons.wb_cloudy_outlined,
                title: 'Asr juristic method',
                subtitle: config.asrMethod.label,
                onTap: () => _pickAsrMethod(context, ref),
              ),
              SettingTile(
                key: const ValueKey('settings-highlat-tile'),
                icon: Icons.public_rounded,
                title: 'High-latitude rule',
                subtitle: config.highLatitudeRule.label,
                onTap: () => _pickHighLatitude(context, ref),
              ),
              SettingTile(
                key: const ValueKey('settings-adjustments-tile'),
                icon: Icons.tune_rounded,
                title: 'Prayer adjustments',
                subtitle: adjustmentsSummary(config.adjustments),
                onTap: () => context.push('/settings/adjustments'),
              ),
              SettingTile(
                key: const ValueKey('settings-sunrise-tile'),
                icon: Icons.wb_sunny_outlined,
                iconColor: p.gold,
                title: 'Show Sunrise',
                subtitle: 'Display Shuruq separately (not a salah)',
                showChevron: false,
                onTap: () => ref
                    .read(settingsControllerProvider.notifier)
                    .setShowSunrise(!settings.showSunrise),
                trailing: Switch(
                  key: const ValueKey('settings-sunrise-switch'),
                  value: settings.showSunrise,
                  onChanged: (value) => ref
                      .read(settingsControllerProvider.notifier)
                      .setShowSunrise(value),
                ),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Notifications',
            children: [
              SettingTile(
                key: const ValueKey('settings-reminders-tile'),
                icon: Icons.notifications_active_outlined,
                title: 'Prayer reminders',
                subtitle: reminderSummary(settings),
                showChevron: false,
                onTap: () => _toggleReminders(context, ref),
                trailing: Switch(
                  key: const ValueKey('settings-reminders-switch'),
                  value: settings.notificationsEnabled,
                  onChanged: (_) => _toggleReminders(context, ref),
                ),
              ),
              SettingTile(
                key: const ValueKey('settings-reminder-details-tile'),
                icon: Icons.edit_notifications_outlined,
                title: 'Timing & reminder style',
                subtitle:
                    'Per-prayer timing, sound / vibrate / silent, test '
                    'notification',
                onTap: () => context.push('/settings/notifications'),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Themes & fonts',
            children: [
              SettingTile(
                key: const ValueKey('settings-theme-tile'),
                icon: Icons.palette_outlined,
                title: 'Themes',
                subtitle: settings.themePreference.label,
                onTap: () => context.push('/settings/themes'),
              ),
              SettingTile(
                key: const ValueKey('settings-fonts-tile'),
                icon: Icons.text_fields_rounded,
                title: 'Fonts',
                subtitle: fontStyleSummary(settings.fontPair),
                onTap: () => context.push('/settings/fonts'),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Format',
            children: [
              SettingTile(
                key: const ValueKey('settings-timeformat-tile'),
                icon: Icons.schedule_rounded,
                title: 'Time format',
                subtitle: settings.timeFormat.label,
                onTap: () => _pickTimeFormat(context, ref),
              ),
              SettingTile(
                key: const ValueKey('settings-language-tile'),
                icon: Icons.translate_rounded,
                title: 'Language',
                subtitle: settings.language.nativeName,
                onTap: () => context.push('/settings/language'),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'Calendar',
            children: [
              SettingTile(
                key: const ValueKey('settings-hijri-tile'),
                icon: Icons.event_available_rounded,
                title: 'Hijri date adjustment',
                subtitle: settings.hijriOffset == 0
                    ? 'Umm al-Qura · no adjustment'
                    : 'Umm al-Qura · ${formatSigned(settings.hijriOffset)} '
                          '${settings.hijriOffset.abs() == 1 ? 'day' : 'days'}',
                onTap: () => _pickHijriOffset(context, ref),
              ),
              SettingTile(
                key: const ValueKey('settings-calendar-tile'),
                icon: Icons.calendar_month_rounded,
                title: 'Calendar settings',
                subtitle: 'Week starts on ${settings.weekStart.label}',
                onTap: () => context.push('/settings/calendar'),
              ),
            ],
          ),
          _SettingsGroup(
            title: 'About',
            children: [
              SettingTile(
                key: const ValueKey('settings-about-tile'),
                icon: Icons.info_outline_rounded,
                title: 'About Salat',
                subtitle: 'Version $version',
                onTap: () => context.push('/settings/about'),
              ),
              SettingTile(
                key: const ValueKey('settings-methodology-tile'),
                icon: Icons.menu_book_outlined,
                title: 'Calculation methodology',
                subtitle: 'How times, Qibla and Hijri dates are worked out',
                onTap: () => context.push('/settings/methodology'),
              ),
              SettingTile(
                key: const ValueKey('settings-privacy-tile'),
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy',
                subtitle: 'No account, no tracking — data stays on your device',
                onTap: () => context.push('/settings/privacy'),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.offline_bolt_outlined, size: 13, color: p.textMuted),
              const SizedBox(width: 5),
              Text(
                'Salat $version · offline-first · no account needed',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textMuted,
                  letterSpacing: 0.1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatefulWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  State<_SettingsGroup> createState() => _SettingsGroupState();
}

class _SettingsGroupState extends State<_SettingsGroup> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < widget.children.length; i++) {
      rows.add(widget.children[i]);
      if (i < widget.children.length - 1) rows.add(const SettingDivider());
    }
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            label: '${widget.title} section',
            onTap: () => setState(() => _expanded = !_expanded),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? SalatCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    borderRadius: 22,
                    child: Column(children: rows),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
