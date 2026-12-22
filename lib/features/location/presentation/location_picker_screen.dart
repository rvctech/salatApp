import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../../shared/models/city.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../settings/application/settings_providers.dart';
import '../application/location_controller.dart';
import '../data/location_service.dart';
import 'city_picker.dart';

/// Location settings: active location, device location, saved locations and
/// offline city search.
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  void _selectCity(City city) {
    final now = ref.read(clockProvider)();
    ref.read(locationControllerProvider.notifier).clearError();
    ref
        .read(settingsControllerProvider.notifier)
        .setActiveLocation(city.toSavedLocation(now: now));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Location set to ${city.fullName}')));
    if (context.canPop()) context.pop();
  }

  void _activateSaved(SavedLocation location) {
    final current = ref.read(activeLocationProvider);
    if (current.id == location.id) return;
    ref.read(locationControllerProvider.notifier).clearError();
    ref
        .read(settingsControllerProvider.notifier)
        .setActiveLocation(location);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Switched to ${location.fullName}')),
      );
  }

  void _removeSaved(SavedLocation location) {
    ref
        .read(settingsControllerProvider.notifier)
        .removeSavedLocation(location.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Removed ${location.displayName}')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final active = settings.activeLocation;
    final saved = settings.savedLocations;
    final locationState = ref.watch(locationControllerProvider);
    final busy = locationState.isLoading;
    final error = locationState.error;
    final now = ref.watch(nowProvider);
    final zoneLabel = timeZoneDisplayLabel(active.timeZoneId, now);

    return SalatSubPage(
      title: 'Location',
      subtitle: 'Device location, saved cities and offline search',
      child: ListView(
        key: const ValueKey('location-screen-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          // Active location summary.
          SalatCard(
            key: const ValueKey('location-active-card'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.18),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        active.isDeviceLocation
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
                            'ACTIVE LOCATION',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                              color: p.textMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            active.fullName,
                            key: const ValueKey('location-active-name'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (active.detailedName != active.fullName) ...[
                            const SizedBox(height: 2),
                            Text(
                              active.detailedName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusPill(
                      label: active.source.label,
                      icon: active.isDeviceLocation
                          ? Icons.gps_fixed_rounded
                          : Icons.touch_app_rounded,
                    ),
                    StatusPill(
                      label: zoneLabel,
                      icon: Icons.schedule_rounded,
                      background: p.surfaceAlt,
                      foreground: p.textSecondary,
                    ),
                    StatusPill(
                      label: active.coordinatesLabel,
                      icon: Icons.public_rounded,
                      background: p.surfaceAlt,
                      foreground: p.textSecondary,
                    ),
                  ],
                ),
                if (active.source == LocationSource.defaultLocation) ...[
                  const SizedBox(height: 10),
                  Text(
                    'This is the provisional starting default for the Kenya '
                    'launch. Choose your own city or use device location below.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                      fontSize: 12,
                      height: 1.42,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('location-use-device-button'),
            onPressed: busy ? null : _useDeviceLocation,
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.gps_fixed_rounded, size: 20),
            label: Text(
              busy ? 'Finding your location…' : 'Use my current location',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'One-time position fix · resolved and stored only on this device. '
            'Times are refreshed for the new location immediately.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            _LocationErrorCard(error: error),
          ],
          const SizedBox(height: 20),
          // Saved locations.
          SectionHeader(
            title: 'Saved locations',
            subtitle: saved.isEmpty
                ? 'Cities you switch away from are saved here for quick switching (up to $kMaxSavedLocations).'
                : '${saved.length} of $kMaxSavedLocations saved · tap to switch',
          ),
          if (saved.isNotEmpty) ...[
            for (final location in saved)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SavedLocationTile(
                  location: location,
                  zoneLabel: timeZoneDisplayLabel(location.timeZoneId, now),
                  onActivate: () => _activateSaved(location),
                  onRemove: () => _removeSaved(location),
                ),
              ),
            if (active.source != LocationSource.defaultLocation)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'The active location is never listed twice — switching keeps '
                  'the previous one here.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 18),
          // Offline city search.
          const SectionHeader(
            title: 'Choose a city',
            subtitle: 'Search 31,000+ cities offline — no internet needed',
          ),
          CitySearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            hintText: tr('Search city, region or country'),
          ),
          CityResultsView(
            query: _query,
            shrinkWrap: true,
            selectedCityId: active.id,
            onSelected: _selectCity,
          ),
          const SizedBox(height: 6),
          Text(
            kGeoNamesAttribution,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              height: 1.4,
              letterSpacing: 0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationErrorCard extends ConsumerWidget {
  const _LocationErrorCard({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(locationServiceProvider);
    final reason = error is LocationServiceException
        ? (error as LocationServiceException).reason
        : null;
    final actions = <Widget>[];
    if (reason == LocationFailureReason.serviceDisabled) {
      actions.add(
        TextButton(
          onPressed: service.openLocationSettings,
          child: const Text('Open location settings'),
        ),
      );
    } else if (reason == LocationFailureReason.permissionDeniedForever ||
        reason == LocationFailureReason.permissionDenied) {
      actions.add(
        TextButton(
          onPressed: service.openAppSettings,
          child: const Text('Open app settings'),
        ),
      );
    }
    return InlineNotice(
      key: const ValueKey('location-error-card'),
      icon: Icons.location_off_outlined,
      color: context.palette.warning,
      title: 'Device location unavailable',
      message: locationErrorMessage(error),
      action: actions.isEmpty ? null : Wrap(spacing: 4, children: actions),
    );
  }
}

class _SavedLocationTile extends StatelessWidget {
  const _SavedLocationTile({
    required this.location,
    required this.zoneLabel,
    required this.onActivate,
    required this.onRemove,
  });

  final SavedLocation location;
  final String zoneLabel;
  final VoidCallback onActivate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('saved-location-${location.id}'),
        onTap: onActivate,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 10, 6, 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  location.isDeviceLocation
                      ? Icons.my_location_rounded
                      : Icons.location_city_rounded,
                  size: 19,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      location.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${location.isDeviceLocation ? 'Saved device location' : 'Saved city'} · '
                      '$zoneLabel',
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
              IconButton(
                key: ValueKey('remove-saved-${location.id}'),
                tooltip: tr('Remove ${location.displayName}'),
                onPressed: onRemove,
                icon: Icon(Icons.close_rounded, size: 19, color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
