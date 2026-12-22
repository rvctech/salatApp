import '../../../core/l10n/app_language.dart';
import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/models/city.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/location_controller.dart';

/// Search field used by the city picker surfaces.
class CitySearchField extends StatelessWidget {
  const CitySearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.autofocus = false,
    this.hintText = 'Search city or country',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      key: const ValueKey('city-search-field'),
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.words,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        color: p.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: tr(hintText),
        prefixIcon: const Icon(Icons.search_rounded, size: 22),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: tr('Clear search'),
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
      ),
    );
  }
}

/// List of city matches for [query] (or featured cities when the query is
/// empty). Watches the offline city dataset and shows loading/error states.
class CityResultsView extends ConsumerWidget {
  const CityResultsView({
    super.key,
    required this.query,
    required this.onSelected,
    this.shrinkWrap = false,
    this.physics,
    this.selectedCityId,
  });

  final String query;
  final ValueChanged<City> onSelected;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final String? selectedCityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(cityDataProvider);
    return data.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: LoadingView(message: 'Loading offline city list…'),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: ErrorView(
          title: 'City list unavailable',
          message:
              'The bundled city list could not be opened. You can still use '
              'the default location or your device location.',
          compact: true,
          onRetry: () => ref.invalidate(cityDataProvider),
        ),
      ),
      data: (_) {
        final repository = ref.read(cityRepositoryProvider);
        final trimmed = query.trim();
        final isSearching = trimmed.isNotEmpty;
        final results = isSearching
            ? repository.search(trimmed)
            : repository.featuredCities();
        if (results.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
            child: Column(
              children: [
                Icon(
                  Icons.travel_explore_rounded,
                  size: 34,
                  color: context.palette.textMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  'No cities match "$trimmed"',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Try a different spelling, a nearby larger town, or search '
                  'by country.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
              ],
            ),
          );
        }

        final children = <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
            child: Text(
              isSearching
                  ? '${results.length} matching cities'
                  : 'Popular cities (Kenya first)',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.palette.textMuted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          for (final city in results)
            _CityTile(
              city: city,
              selected: selectedCityId != null && city.id == selectedCityId,
              onTap: () => onSelected(city),
            ),
        ];

        if (shrinkWrap) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          );
        }
        return ListView(
          physics: physics,
          padding: const EdgeInsets.only(bottom: 12),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: children,
        );
      },
    );
  }
}

class _CityTile extends StatelessWidget {
  const _CityTile({
    required this.city,
    required this.onTap,
    this.selected = false,
  });

  final City city;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? p.nextSurface : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? p.nextBorder : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('city-tile-${city.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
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
                    Icons.location_city_rounded,
                    size: 20,
                    color: p.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        city.asciiName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${city.subtitle} · ${city.timeZoneId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 20, color: p.accent)
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: p.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the searchable city picker in a bottom sheet. Returns the selected
/// city, or null when dismissed.
Future<City?> showCityPickerSheet(
  BuildContext context, {
  String? selectedCityId,
  String title = 'Choose a city',
}) {
  return showModalBottomSheet<City>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return _CityPickerSheet(
        title: title,
        selectedCityId: selectedCityId,
      );
    },
  );
}

class _CityPickerSheet extends ConsumerStatefulWidget {
  const _CityPickerSheet({required this.title, this.selectedCityId});

  final String title;
  final String? selectedCityId;

  @override
  ConsumerState<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends ConsumerState<_CityPickerSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.padding.top) * 0.86;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 21,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Works offline · no internet needed',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: CitySearchField(
                controller: _controller,
                autofocus: false,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: CityResultsView(
                query: _query,
                selectedCityId: widget.selectedCityId,
                onSelected: (city) => Navigator.of(context).pop(city),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Text(
                kGeoNamesAttribution,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: p.textMuted,
                  height: 1.35,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

