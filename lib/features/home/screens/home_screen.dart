import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/prayer_order.dart';
import '../../../core/utils/prayer_status.dart';
import '../../../core/utils/time_utils.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/prayer_data.dart';
import '../../../widgets/icons/app_icons.dart';
import '../../notifications/service/notification_service.dart';
import '../../search/screens/search_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/location_provider.dart';
import '../providers/prayer_provider.dart';
import '../widgets/home_widget_service.dart';
import '../widgets/islamic_background.dart';
import '../views/error_view.dart';
import '../views/results_view.dart';
import '../views/welcome_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  void _onLocationChanged(
    AsyncValue<LocationInfo?>? _,
    AsyncValue<LocationInfo?> next,
  ) {
    if (!mounted) return;
    final location = next.valueOrNull;
    final settings = ref.read(settingsProvider).valueOrNull;
    if (location != null && settings != null) {
      ref.read(prayerProvider.notifier).fetch(
            location: location,
            settings: settings,
          );
    } else if (location == null && !next.isLoading) {
      ref.read(locationProvider.notifier).detect();
    }
  }

  void _onSettingsChanged(
    AsyncValue<AppSettings>? _,
    AsyncValue<AppSettings> next,
  ) {
    if (!mounted) return;
    final location = ref.read(locationProvider).valueOrNull;
    if (location != null && next.hasValue) {
      ref.read(prayerProvider.notifier).fetch(
            location: location,
            settings: next.requireValue,
          );
    }
  }

  Future<void> _refresh() async {
    final location = ref.read(locationProvider).valueOrNull;
    final settings = ref.read(settingsProvider).valueOrNull;
    if (location != null && settings != null) {
      await ref.read(prayerProvider.notifier).fetch(
            location: location,
            settings: settings,
          );
    }
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _locate() async {
    await ref.read(locationProvider.notifier).detect();
    if (!mounted) return;
    final location = ref.read(locationProvider).valueOrNull;
    final settings = ref.read(settingsProvider).valueOrNull;
    if (location != null && settings != null) {
      ref.read(prayerProvider.notifier).fetch(
            location: location,
            settings: settings,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(locationProvider, _onLocationChanged);
    ref.listen(settingsProvider, _onSettingsChanged);

    final locationAsync = ref.watch(locationProvider);
    final prayerAsync = ref.watch(prayerProvider);
    final settingsAsync = ref.watch(settingsProvider);

    final location = locationAsync.valueOrNull;
    final prayerData = prayerAsync.valueOrNull;
    final isLoading = locationAsync.isLoading || prayerAsync.isLoading;
    final hasData = prayerData != null && location != null;
    final hasError = prayerAsync.hasError && !hasData;

    // Update home widget when prayer data changes
    ref.listen(prayerProvider, (_, next) {
      final pd = next.valueOrNull;
      if (pd == null) return;
      final tz = pd.timezone;
      final nowMs = zonedNowMs(tz, DateTime.now().millisecondsSinceEpoch);
      final status = getStatus(salahOrder, pd.timings, tz, nowMs);
      final remaining = countdown(status.next.ms - nowMs);
      final nextTime =
          formatHM(status.next.h, status.next.m, true);
      HomeWidgetService.update(
        prayerName: status.next.name,
        prayerTime: nextTime,
        countdown: remaining,
      );

      // Request notification permission on first successful fetch
      NotificationService.requestPermission();
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: hasData
          ? AppBar(
              flexibleSpace: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.deep.withValues(alpha: 0.9),
                      AppColors.deep.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: AppIcons.search(size: 20),
                  onPressed: _openSearch,
                  tooltip: AppStrings.searchCity,
                ),
                IconButton(
                  icon: AppIcons.locate(size: 20),
                  onPressed: _locate,
                  tooltip: AppStrings.useMyLocation,
                ),
                IconButton(
                  icon: AppIcons.gear(size: 20),
                  onPressed: _openSettings,
                  tooltip: AppStrings.settings,
                ),
              ],
            )
          : null,
      body: Stack(
        children: [
          const IslamicBackground(),
          SafeArea(
            child: RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.night,
              onRefresh: _refresh,
              child: _buildBody(
                locationAsync,
                prayerAsync,
                settingsAsync,
                location,
                prayerData,
                isLoading,
                hasData,
                hasError,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    AsyncValue<LocationInfo?> locationAsync,
    AsyncValue<PrayerData?> prayerAsync,
    AsyncValue<AppSettings> settingsAsync,
    LocationInfo? location,
    PrayerData? prayerData,
    bool isLoading,
    bool hasData,
    bool hasError,
  ) {
    if (hasData) {
      return ResultsView(
        data: prayerData!,
        location: location!,
      );
    }

    if (hasError) {
      return ErrorView(
        message: prayerAsync.hasError
            ? _errorMessage(prayerAsync.error)
            : AppStrings.somethingWentWrong,
        onRetry: _locate,
        onSearch: _openSearch,
        locating: locationAsync.isLoading,
      );
    }

    String? hint;
    var permissionForever = false;
    if (locationAsync.hasError) {
      hint = _errorMessage(locationAsync.error);
      permissionForever = _isPermissionDeniedForever(locationAsync.error);
    }

    return WelcomeView(
      busy: isLoading,
      hint: hint,
      onLocate: _locate,
      onSearch: _openSearch,
      isPermissionDenied: permissionForever,
    );
  }

  String _errorMessage(Object? error) {
    if (error is Exception) {
      final msg = error.toString();
      if (msg.contains('PERMISSION_DENIED_FOREVER')) {
        return 'Location permission permanently denied. Enable it in app settings.';
      }
      if (msg.contains('PERMISSION_DENIED')) {
        return 'Location permission denied. Search a city instead.';
      }
      if (msg.contains('LOCATION_SERVICE_DISABLED')) {
        return 'Location services are turned off. Enable them and try again.';
      }
      if (msg.contains('POSITION_UNAVAILABLE') || msg.contains('unavailable')) {
        return 'Location unavailable. Search a city instead.';
      }
      if (msg.contains('timeout') || msg.contains('Timeout')) {
        return 'Location request timed out. Search a city instead.';
      }
      return msg.replaceFirst('Exception: ', '');
    }
    return AppStrings.somethingWentWrong;
  }

  bool _isPermissionDeniedForever(Object? error) {
    if (error is Exception) {
      return error.toString().contains('PERMISSION_DENIED_FOREVER');
    }
    return false;
  }
}
