import '../../../core/l10n/app_language.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/sound_service.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';
import '../../notifications/application/notification_scheduler.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../prayer_times/presentation/prayer_visuals.dart';
import '../application/settings_providers.dart';
import '../domain/app_settings.dart';

/// Timing presets offered for each prayer reminder.
const List<int> kReminderTimingOptions = [0, 5, 10, 15, 30, 60];

/// Per-prayer reminder configuration plus permission and troubleshooting help.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool? _systemPermission;
  bool? _exactAlarmAllowed;
  bool _busy = false;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSystemState());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the system notification settings (opened through
    // "Open system settings") must re-check the permission automatically,
    // otherwise the screen keeps showing the stale "blocked" notice even
    // after the user has allowed notifications.
    if (state == AppLifecycleState.resumed) {
      _refreshSystemState();
    }
  }

  Future<void> _refreshSystemState() async {
    if (!mounted) return;
    final scheduler = ref.read(notificationSchedulerProvider);
    bool permission = false;
    bool exact = true;
    try {
      permission = await scheduler.hasSystemPermission();
      if (_isAndroid) exact = await scheduler.hasExactAlarmAccess();
    } catch (_) {
      // Leave defaults; UI still works.
    }
    if (!mounted) return;
    setState(() {
      _systemPermission = permission;
      _exactAlarmAllowed = exact;
    });
  }

  Future<void> _toggleMaster(bool enable) async {
    if (_busy) return;
    setState(() => _busy = true);
    final scheduler = ref.read(notificationSchedulerProvider);
    try {
      if (!enable) {
        await scheduler.disable();
      } else {
        final granted = await scheduler.requestPermissionAndEnable();
        if (!granted && mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: const Text(
                  'Notification permission was not granted. Allow '
                  'notifications for Salat in system settings.',
                ),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: scheduler.openSystemSettings,
                ),
              ),
            );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refreshSystemState();
    }
  }

  Future<void> _enableWithRetry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(notificationSchedulerProvider)
          .requestPermissionAndEnable();
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refreshSystemState();
    }
  }

  Future<void> _openSystemSettings() async {
    await ref.read(notificationSchedulerProvider).openSystemSettings();
  }

  Future<void> _sendTest() async {
    if (_busy) return;
    setState(() => _busy = true);
    bool ok = false;
    try {
      ok = await ref
          .read(notificationSchedulerProvider)
          .sendTestNotification();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Test reminder sent — it should appear in your notification '
                      'shade shortly.'
                : 'Could not show a test reminder. Check that notifications '
                      'are allowed for Salat.',
          ),
        ),
      );
    await _refreshSystemState();
  }

  Future<void> _requestExactAlarms() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(notificationSchedulerProvider)
          .requestExactAlarmAccess();
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refreshSystemState();
    }
  }

  void _updateReminder(Prayer prayer, PrayerReminder Function(PrayerReminder) update) {
    final controller = ref.read(settingsControllerProvider.notifier);
    final current = ref.read(settingsControllerProvider).reminderFor(prayer);
    controller.setPrayerReminder(prayer, update(current));
  }

  /// Plays a preview of one combined choice (`sound` in `voice`).
  Future<void> _previewChoice(AlertSound sound, AdhanVoice voice) async {
    final player = ref.read(soundServiceProvider);
    await player.stopAdhan();
    if (!mounted) return;
    switch (sound) {
      case AlertSound.ping:
        await player.playPing();
      case AlertSound.adhanShort:
        await player.playAdhanShort(voice: voice);
      case AlertSound.adhanFull:
        await player.playAdhanFull(voice: voice);
    }
  }

  /// Selects one combined Alert sound row: a length in a voice, or ping
  /// (which keeps the previously chosen voice for later adhan rows).
  /// Hearing the choice immediately makes voice/length differences obvious.
  void _selectChoice(AlertSound sound, AdhanVoice voice) {
    final effectiveVoice = sound == AlertSound.ping
        ? ref.read(settingsControllerProvider).adhanVoice
        : voice;
    ref
        .read(settingsControllerProvider.notifier)
        .setAlertSoundAndVoice(sound, effectiveVoice);
    unawaited(_previewChoice(sound, effectiveVoice));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final enabled = settings.notificationsEnabled;
    final permissionBlocked =
        enabled && _systemPermission == false;
    final reminderCount = settings.enabledReminderCount;

    return SalatSubPage(
      title: 'Prayer reminders',
      subtitle: 'Local notifications · scheduled on this device',
      child: ListView(
        key: const ValueKey('notifications-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // Master switch.
          SalatCard(
            key: const ValueKey('reminders-master-card'),
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    enabled
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_outlined,
                    color: p.gold,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Prayer reminders',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        enabled
                            ? (reminderCount == 0
                                  ? 'On · choose at least one prayer below'
                                  : 'On · $reminderCount of '
                                        '${Prayer.salahPrayers.length} prayers '
                                        'enabled')
                            : 'Off · nothing is scheduled',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: enabled
                              ? (p.isDark ? p.gold : p.accent)
                              : p.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: const ValueKey('notifications-master-switch'),
                  value: enabled,
                  onChanged: _busy ? null : (value) => _toggleMaster(value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (permissionBlocked) ...[
            InlineNotice(
              key: const ValueKey('reminders-permission-blocked'),
              icon: Icons.lock_outline_rounded,
              color: p.warning,
              title: 'Notifications are blocked in system settings',
              message:
                  'Reminders are switched on in Salat, but Android or iOS is '
                  'blocking notifications for this app. Allow notifications '
                  'for Salat in system settings, then check again.',
              action: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  TextButton(
                    key: const ValueKey('reminders-open-settings-button'),
                    onPressed: _openSystemSettings,
                    child: const Text('Open system settings'),
                  ),
                  TextButton(
                    key: const ValueKey('reminders-recheck-button'),
                    onPressed: _refreshSystemState,
                    child: const Text('Check again'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ] else if (!enabled) ...[
            InlineNotice(
              key: const ValueKey('reminders-off-notice'),
              icon: Icons.notifications_none_rounded,
              message:
                  'Reminders are off. Turn them on when you are ready — Salat '
                  'will ask for notification permission at that moment, not '
                  'before. Everything else in the app works without it.',
              action: TextButton(
                key: const ValueKey('reminders-enable-button'),
                onPressed: _busy ? null : _enableWithRetry,
                child: const Text('Turn on reminders'),
              ),
            ),
            const SizedBox(height: 12),
          ] else if (reminderCount == 0) ...[
            const InlineNotice(
              key: ValueKey('reminders-none-selected-notice'),
              icon: Icons.info_outline_rounded,
              message:
                  'Every prayer reminder is switched off below, so nothing '
                  'will be scheduled. Enable at least one prayer.',
            ),
            const SizedBox(height: 12),
          ],
          // Per-prayer cards.
          SectionHeader(
            title: 'Reminders by prayer',
            subtitle:
                'Choose a timing and style for each of the five daily '
                'prayers',
          ),
          for (final prayer in Prayer.salahPrayers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PrayerReminderCard(
                prayer: prayer,
                reminder: settings.reminderFor(prayer),
                onToggle: (value) => _updateReminder(
                  prayer,
                  (current) => current.copyWith(enabled: value),
                ),
                onTiming: (minutes) => _updateReminder(
                  prayer,
                  (current) => current.copyWith(minutesBefore: minutes),
                ),
                onStyle: (style) => _updateReminder(
                  prayer,
                  (current) => current.copyWith(style: style),
                ),
              ),
            ),
          const SizedBox(height: 8),
          const SectionHeader(
            title: 'Alert sound',
            subtitle: 'Played when a reminder’s style is Sound',
          ),
          SalatCard(
            key: const ValueKey('alert-sound-card'),
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: [
                _AlertSoundOptionRow(
                  rowId: 'ping',
                  label: AlertSound.ping.label,
                  description: AlertSound.ping.description,
                  icon: Icons.graphic_eq_rounded,
                  selected: settings.alertSound == AlertSound.ping,
                  onSelect: () =>
                      _selectChoice(AlertSound.ping, AdhanVoice.classic),
                  onPreview: () =>
                      _previewChoice(AlertSound.ping, AdhanVoice.classic),
                ),
                for (final voice in AdhanVoice.values) ...[
                  const Divider(height: 1, indent: 12),
                  _VoiceGroupHeader(label: voice.label),
                  _AlertSoundOptionRow(
                    rowId: '${voice.id}-short',
                    label: '${AlertSound.adhanShort.label} · ${voice.label}',
                    description: AlertSound.adhanShort.description,
                    icon: Icons.campaign_outlined,
                    selected:
                        settings.alertSound == AlertSound.adhanShort &&
                        settings.adhanVoice == voice,
                    onSelect: () =>
                        _selectChoice(AlertSound.adhanShort, voice),
                    onPreview: () =>
                        _previewChoice(AlertSound.adhanShort, voice),
                  ),
                  const Divider(height: 1, indent: 62),
                  _AlertSoundOptionRow(
                    rowId: '${voice.id}-full',
                    label: '${AlertSound.adhanFull.label} · ${voice.label}',
                    description: AlertSound.adhanFull.description,
                    icon: Icons.campaign_rounded,
                    selected:
                        settings.alertSound == AlertSound.adhanFull &&
                        settings.adhanVoice == voice,
                    onSelect: () => _selectChoice(AlertSound.adhanFull, voice),
                    onPreview: () =>
                        _previewChoice(AlertSound.adhanFull, voice),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap to choose — you will hear a preview. Reminders set to Vibrate '
            'or Silent are not affected. On Android the adhan plays on the '
            'alarm audio stream so it is audible even when media volume is '
            'low. On iPhone, notification sounds are limited to 30 seconds, '
            'so the Full adhan notifies with the short adhan (opening takbir) '
            'while previews still play the full recording.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.tonalIcon(
            key: const ValueKey('test-notification-button'),
            onPressed: _busy ? null : _sendTest,
            icon: const Icon(Icons.notifications_active_outlined, size: 20),
            label: const Text('Send a test notification'),
          ),
          const SizedBox(height: 6),
          Text(
            'Uses the style of your first enabled prayer and the alert sound '
            'above. On Android 13+ and iOS, the system may ask for notification '
            'permission if it has not been granted yet.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          if (_isAndroid) ...[
            const SizedBox(height: 14),
            if (_exactAlarmAllowed == false)
              InlineNotice(
                key: const ValueKey('exact-alarm-notice'),
                icon: Icons.alarm_rounded,
                color: p.warning,
                title: 'Exact alarms are not allowed',
                message:
                    'Without exact-alarm access, Android may delay reminders '
                    'by a few minutes to save battery. Allow “Alarms & '
                    'reminders” for Salat in system settings to have them '
                    'arrive on time.',
                action: TextButton(
                  key: const ValueKey('exact-alarm-button'),
                  onPressed: _busy ? null : _requestExactAlarms,
                  child: const Text('Allow exact alarms'),
                ),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.alarm_on_rounded,
                    size: 16,
                    color: p.success,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Exact alarms are allowed — reminders can arrive on time.',
                      key: const ValueKey('exact-alarm-ok'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
          ],
          const SizedBox(height: 18),
          // Honest notes and troubleshooting.
          SalatCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.help_outline_rounded, size: 19, color: p.accent),
                    const SizedBox(width: 8),
                    Text(
                      'How reminders work',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _HelpRow(
                  icon: Icons.event_repeat_rounded,
                  text:
                      'Reminders are scheduled locally for the next '
                      '$kNotificationHorizonDays days and refreshed whenever '
                      'you open Salat or change a setting. No server is '
                      'involved.',
                ),
                const _HelpRow(
                  icon: Icons.notifications_paused_outlined,
                  text:
                      'Reminders arrive as notifications. Choose Ping, Short '
                      'adhan (the opening takbir) or Full adhan as the alert '
                      'sound above — every prayer can also use Sound, Vibrate '
                      'or Silent individually.',
                ),
                const _HelpRow(
                  icon: Icons.do_not_disturb_on_outlined,
                  text:
                      'Do Not Disturb, Focus modes, battery savers and some '
                      'phone makers’ background limits (Xiaomi, Huawei, '
                      'Samsung, Oppo, vivo…) can delay or silence '
                      'notifications. Allow Salat to run in the background '
                      'and exclude it from battery optimisation if reminders '
                      'arrive late.',
                ),
                const _HelpRow(
                  icon: Icons.volume_up_outlined,
                  text:
                      'On Android, each style (sound, vibrate, silent) uses '
                      'its own notification channel, so you can fine-tune '
                      'sound or vibration for Salat in system settings.',
                ),
                const _HelpRow(
                  icon: Icons.privacy_tip_outlined,
                  text:
                      'Reminders are generated on-device from your location '
                      'and calculation settings. Nothing is uploaded.',
                  last: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerReminderCard extends StatelessWidget {
  const _PrayerReminderCard({
    required this.prayer,
    required this.reminder,
    required this.onToggle,
    required this.onTiming,
    required this.onStyle,
  });

  final Prayer prayer;
  final PrayerReminder reminder;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onTiming;
  final ValueChanged<ReminderStyle> onStyle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final enabled = reminder.enabled;
    return SalatCard(
      key: ValueKey('reminder-card-${prayer.key}'),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      borderRadius: 22,
      borderColor: enabled
          ? (p.isDark ? p.border : p.border)
          : p.divider,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: enabled
                      ? p.accent.withValues(alpha: p.isDark ? 0.18 : 0.11)
                      : p.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  prayerIcon(prayer),
                  size: 21,
                  color: enabled ? p.accent : p.textMuted,
                ),
              ),
              const SizedBox(width: 11),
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
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: enabled ? p.textPrimary : p.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          prayer.arabicName,
                          style: AppTypography.arabic(
                            size: 17,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      enabled ? _timingSummary(reminder) : 'Reminder off',
                      key: ValueKey('reminder-summary-${prayer.key}'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: enabled
                            ? (p.isDark ? p.gold : p.accent)
                            : p.textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: ValueKey('reminder-switch-${prayer.key}'),
                value: enabled,
                onChanged: onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WHEN',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final minutes in kReminderTimingOptions)
                        _TimingChip(
                          key: ValueKey(
                            'reminder-timing-${prayer.key}-$minutes',
                          ),
                          label: minutes == 0
                              ? 'At prayer time'
                              : '$minutes min before',
                          selected: reminder.minutesBefore == minutes,
                          onTap: () => onTiming(minutes),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'STYLE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final style in ReminderStyle.values)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: style == ReminderStyle.values.last
                                  ? 0
                                  : 6,
                            ),
                            child: _StyleOption(
                              key: ValueKey(
                                'reminder-style-${prayer.key}-${style.id}',
                              ),
                              style: style,
                              selected: reminder.style == style,
                              onTap: () => onStyle(style),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reminder.style.description,
                    key: ValueKey('reminder-style-description-${prayer.key}'),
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
        ],
      ),
    );
  }

  static String _timingSummary(PrayerReminder reminder) {
    final when = reminder.isAtPrayerTime
        ? 'At prayer time'
        : '${reminder.minutesBefore} min before';
    return '$when · ${reminder.style.label}';
  }
}

class _TimingChip extends StatelessWidget {
  const _TimingChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: selected ? p.primary : p.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: selected ? p.primary : p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? p.onPrimary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StyleOption extends StatelessWidget {
  const _StyleOption({
    super.key,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final ReminderStyle style;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (style) {
    ReminderStyle.sound => Icons.volume_up_rounded,
    ReminderStyle.vibrate => Icons.vibration_rounded,
    ReminderStyle.silent => Icons.notifications_off_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: selected ? p.nextSurface : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(
          color: selected ? p.nextBorder : p.border,
          width: selected ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icon,
                size: 19,
                color: selected ? p.accent : p.textSecondary,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  style.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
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

/// Small group heading inside the combined Alert sound card (one per
/// adhan voice).
class _VoiceGroupHeader extends StatelessWidget {
  const _VoiceGroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: p.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            fontSize: 10.5,
          ),
        ),
      ),
    );
  }
}

/// One combined Alert sound choice: ping, or a short/full adhan in a
/// specific voice. Tapping selects it (and previews it); the play button
/// previews it without changing the selection.
class _AlertSoundOptionRow extends StatelessWidget {
  const _AlertSoundOptionRow({
    required this.rowId,
    required this.label,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onSelect,
    required this.onPreview,
  });

  final String rowId;
  final String label;
  final String description;
  final IconData icon;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            key: ValueKey('alert-sound-$rowId'),
            onTap: onSelect,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? p.accent.withValues(alpha: p.isDark ? 0.20 : 0.13)
                          : p.surfaceAlt,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: selected ? p.accent : p.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? (p.isDark ? p.gold : p.accent)
                                : p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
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
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: selected
                        ? p.accent
                        : p.textMuted.withValues(alpha: 0.55),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: IconButton(
            key: ValueKey('preview-alert-sound-$rowId'),
            tooltip: tr('Preview $label'),
            onPressed: onPreview,
            icon: Icon(
              Icons.play_circle_outline_rounded,
              size: 25,
              color: p.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.icon, required this.text, this.last = false});

  final IconData icon;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: p.textMuted),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.textSecondary,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
