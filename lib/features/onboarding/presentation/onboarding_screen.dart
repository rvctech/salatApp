import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_mark.dart';
import '../../../shared/widgets/state_views.dart';
import '../../location/application/location_controller.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/city_picker.dart';
import '../../notifications/application/notification_scheduler.dart';
import '../../settings/application/settings_providers.dart';

/// Three-step onboarding: welcome, location (device or manual city with a
/// default fallback), and optional prayer reminders. No permission is ever
/// required to continue.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _pageCount = 3;

  final PageController _pageController = PageController();
  int _page = 0;
  bool _requestingReminders = false;
  bool? _remindersGranted;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    setState(() => _page = page.clamp(0, _pageCount - 1));
    _pageController.animateToPage(
      _page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() {
    if (_page < _pageCount - 1) {
      _goToPage(_page + 1);
    }
  }

  void _finish() {
    ref.read(settingsControllerProvider.notifier).completeOnboarding();
    if (mounted) context.go('/home');
  }

  Future<void> _useDeviceLocation() async {
    await ref.read(locationControllerProvider.notifier).useDeviceLocation();
    if (!mounted) return;
    final state = ref.read(locationControllerProvider);
    if (!state.hasError) {
      final active = ref.read(activeLocationProvider);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Location set to ${active.fullName}')),
        );
    }
  }

  Future<void> _chooseCity() async {
    final active = ref.read(activeLocationProvider);
    final city = await showCityPickerSheet(context, selectedCityId: active.id);
    if (city == null || !mounted) return;
    ref.read(locationControllerProvider.notifier).clearError();
    final now = ref.read(clockProvider)();
    ref
        .read(settingsControllerProvider.notifier)
        .setActiveLocation(city.toSavedLocation(now: now));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Location set to ${city.fullName}')));
  }

  Future<void> _enableReminders() async {
    if (_requestingReminders) return;
    setState(() => _requestingReminders = true);
    final granted = await ref
        .read(notificationSchedulerProvider)
        .requestPermissionAndEnable();
    if (!mounted) return;
    setState(() {
      _requestingReminders = false;
      _remindersGranted = granted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SalatBackground(
      child: Column(
        key: const ValueKey('onboarding-screen'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
            child: Row(
              children: [
                _StepDots(count: _pageCount, current: _page),
                const Spacer(),
                if (_page < _pageCount - 1)
                  TextButton(
                    key: const ValueKey('onboarding-skip'),
                    onPressed: _finish,
                    child: const Text('Skip'),
                  )
                else
                  const SizedBox(height: 40),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _page = index),
              children: [
                _WelcomePage(arabicStyle: AppTypography.arabic()),
                _LocationPage(
                  onUseDevice: _useDeviceLocation,
                  onChooseCity: _chooseCity,
                ),
                _RemindersPage(
                  requesting: _requestingReminders,
                  granted: _remindersGranted,
                  onEnable: _enableReminders,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: _buildBottomBar(context, p),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, SalatPalette p) {
    switch (_page) {
      case 0:
        return FilledButton(
          key: const ValueKey('onboarding-get-started'),
          onPressed: _next,
          child: const Text('Get started'),
        );
      case 1:
        return FilledButton(
          key: const ValueKey('onboarding-continue'),
          onPressed: _next,
          child: const Text('Continue'),
        );
      default:
        final granted = _remindersGranted == true;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (granted)
              FilledButton.icon(
                key: const ValueKey('onboarding-start'),
                onPressed: _finish,
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: const Text('Start using Salat'),
              )
            else ...[
              FilledButton.icon(
                key: const ValueKey('onboarding-enable-reminders'),
                onPressed: _requestingReminders ? null : _enableReminders,
                icon: _requestingReminders
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Icon(Icons.notifications_active_outlined, size: 20),
                label: Text(
                  _requestingReminders
                      ? 'Requesting permission…'
                      : 'Enable reminders',
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('onboarding-without-reminders'),
                onPressed: _requestingReminders ? null : _finish,
                child: const Text('Continue without reminders'),
              ),
            ],
          ],
        );
    }
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.only(right: 6),
            width: i == current ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == current ? p.primary : p.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

class _PageLayout extends StatelessWidget {
  const _PageLayout({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.arabicStyle});

  final TextStyle arabicStyle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return _PageLayout(
      children: [
        const SizedBox(height: 6),
        Center(child: SalatMark(size: 96)),
        const SizedBox(height: 16),
        Text(
          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: arabicStyle.copyWith(
            fontSize: 23,
            color: p.isDark ? p.gold : p.accent,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Salat',
          textAlign: TextAlign.center,
          style: theme.textTheme.displayMedium?.copyWith(
            fontSize: 38,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Peaceful, private prayer times — wherever you are.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: p.textSecondary,
            fontSize: 15,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),
        const _FeatureTile(
          icon: Icons.schedule_rounded,
          title: 'Accurate prayer times, offline',
          description:
              'Calculated on your device for your exact location, with '
              'recognised calculation methods you can adjust.',
        ),
        const SizedBox(height: 8),
        const _FeatureTile(
          icon: Icons.notifications_none_rounded,
          title: 'Gentle prayer reminders',
          description:
              'Local notifications at prayer time or a few minutes before — '
              'sound, vibration or silent, per prayer.',
        ),
        const SizedBox(height: 8),
        const _FeatureTile(
          icon: Icons.explore_rounded,
          title: 'Qibla & Hijri calendar',
          description:
              'A true-north Qibla compass with clear guidance, plus an Islamic '
              'calendar with key dates and moon-sighting adjustment.',
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 21, color: p.isDark ? p.gold : p.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.42,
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

class _LocationPage extends ConsumerWidget {
  const _LocationPage({required this.onUseDevice, required this.onChooseCity});

  final Future<void> Function() onUseDevice;
  final Future<void> Function() onChooseCity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final location = ref.watch(activeLocationProvider);
    final locationState = ref.watch(locationControllerProvider);
    final busy = locationState.isLoading;
    final error = locationState.error;
    final now = ref.watch(clockProvider)();
    final zoneLabel = timeZoneDisplayLabel(location.timeZoneId, now);

    return _PageLayout(
      children: [
        const SizedBox(height: 4),
        _PageIcon(
          icon: Icons.my_location_rounded,
          background: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
          foreground: p.isDark ? p.accent : p.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Where are you praying?',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text(
          'Prayer times, the Qibla direction and the date depend on your '
          'location. Salat uses your position only on this device — it is '
          'never uploaded anywhere.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: p.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        SalatCard(
          key: const ValueKey('onboarding-location-card'),
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  location.isDeviceLocation
                      ? Icons.my_location_rounded
                      : Icons.location_on_rounded,
                  color: p.gold,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CURRENT SELECTION',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      location.fullName,
                      key: const ValueKey('onboarding-active-location'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      location.source == LocationSource.defaultLocation
                          ? 'Starting default · ${location.region ?? 'Kenya'} · $zoneLabel'
                          : '${location.source.label} · $zoneLabel',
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
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('onboarding-use-location'),
          onPressed: busy ? null : onUseDevice,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              : const Icon(Icons.gps_fixed_rounded, size: 20),
          label: Text(busy ? 'Finding your location…' : 'Use my location'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const ValueKey('onboarding-choose-city'),
          onPressed: busy ? null : onChooseCity,
          icon: const Icon(Icons.search_rounded, size: 20),
          label: const Text('Choose a city instead'),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          _LocationErrorNotice(error: error),
        ],
        const SizedBox(height: 12),
        Text(
          location.source == LocationSource.defaultLocation
              ? 'Continuing will use ${location.fullName} as a starting default. '
                'You can change it anytime from the home screen or Settings.'
              : 'You can change or refine your location anytime from Settings.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: p.textMuted,
            fontSize: 12,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _LocationErrorNotice extends ConsumerWidget {
  const _LocationErrorNotice({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(locationServiceProvider);
    final reason = error is LocationServiceException
        ? (error as LocationServiceException).reason
        : null;
    final message = locationErrorMessage(error);
    final actions = <Widget>[];
    if (reason == LocationFailureReason.serviceDisabled) {
      actions.add(
        TextButton(
          onPressed: service.openLocationSettings,
          child: const Text('Open location settings'),
        ),
      );
    } else if (reason == LocationFailureReason.permissionDeniedForever) {
      actions.add(
        TextButton(
          onPressed: service.openAppSettings,
          child: const Text('Open app settings'),
        ),
      );
    }
    return InlineNotice(
      key: const ValueKey('onboarding-location-error'),
      icon: Icons.location_off_outlined,
      color: context.palette.warning,
      title: 'Location not available',
      message: '$message You can pick your city instead — everything works '
          'offline with a manual city.',
      action: actions.isEmpty
          ? null
          : Wrap(spacing: 4, children: actions),
    );
  }
}

class _RemindersPage extends StatelessWidget {
  const _RemindersPage({
    required this.requesting,
    required this.granted,
    required this.onEnable,
  });

  final bool requesting;
  final bool? granted;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return _PageLayout(
      children: [
        const SizedBox(height: 4),
        _PageIcon(
          icon: Icons.notifications_active_outlined,
          background: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.2),
          foreground: p.gold,
        ),
        const SizedBox(height: 16),
        Text(
          'Never miss a prayer',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text(
          'Salat can send a local reminder for each prayer — at prayer time or '
          'a few minutes before. Choose sound, vibration or silent for every '
          'prayer in Settings.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: p.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        const _FeatureTile(
          icon: Icons.tune_rounded,
          title: 'You are in control',
          description:
              'All five prayers start enabled at prayer time. Turn any prayer '
              'off, change the timing, or silence individual reminders.',
        ),
        const SizedBox(height: 8),
        const _FeatureTile(
          icon: Icons.schedule_send_outlined,
          title: 'Scheduled on your device',
          description:
              'Reminders are scheduled locally for the next $kNotificationHorizonDays '
              'days and refreshed automatically — no server or account needed.',
        ),
        const SizedBox(height: 14),
        if (granted == true) ...[
          const InlineNotice(
            key: ValueKey('onboarding-reminders-granted'),
            icon: Icons.check_circle_outline_rounded,
            title: 'Reminders are on',
            message:
                'You will be notified at prayer time for each of the five '
                'daily prayers. Personalise timing and style in '
                'Settings → Notifications.',
          ),
        ] else if (granted == false) ...[
          InlineNotice(
            key: const ValueKey('onboarding-reminders-denied'),
            icon: Icons.notifications_off_outlined,
            color: p.warning,
            title: 'Reminders stay off',
            message:
                'Notification permission was not granted. That is completely '
                'fine — you can turn reminders on later in Settings. If you '
                'changed your mind, enable notifications for Salat in system '
                'settings.',
          ),
        ] else ...[
          const InlineNotice(
            icon: Icons.lock_outline_rounded,
            message:
                'Salat sends prayer reminders as notifications. You can choose '
                'a gentle ping, the short adhan or the full adhan as the alert '
                'sound in Settings. Your phone’s Focus or Do Not Disturb '
                'settings can affect delivery.',
          ),
          const SizedBox(height: 10),
          Text(
            'Skipping is fine — every other feature works without '
            'notifications.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
          ),
        ],
      ],
    );
  }
}

class _PageIcon extends StatelessWidget {
  const _PageIcon({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(color: foreground.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, size: 38, color: foreground),
      ),
    );
  }
}

