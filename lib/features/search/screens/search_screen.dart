import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/place_suggestion.dart';
import '../../../widgets/icons/app_icons.dart';
import '../../home/providers/location_provider.dart';
import '../../home/providers/prayer_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  int _activeIndex = -1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onSelect(LocationInfo loc) async {
    await ref.read(locationProvider.notifier).selectPlace(loc);
    if (!mounted) return;

    final settings = ref.read(settingsProvider).valueOrNull;
    if (settings != null) {
      await ref
          .read(prayerProvider.notifier)
          .fetch(location: loc, settings: settings);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _onUseLocation() async {
    await ref.read(locationProvider.notifier).detect();
    if (!mounted) return;

    final location = ref.read(locationProvider).valueOrNull;
    final settings = ref.read(settingsProvider).valueOrNull;
    if (location != null && settings != null) {
      await ref
          .read(prayerProvider.notifier)
          .fetch(location: location, settings: settings);
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = ref.watch(searchProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: AppColors.night.withValues(alpha: 0.9),
        title: const Text(AppStrings.findLocation),
        leading: IconButton(
          icon: AppIcons.close(size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.night, AppColors.deep],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _controller,
                  onChanged: (v) {
                    _activeIndex = -1;
                    ref.read(searchProvider.notifier).search(v);
                  },
                  onSubmitted: (v) {
                    _activeIndex = -1;
                    ref.read(searchProvider.notifier).search(v);
                  },

                  decoration: InputDecoration(
                    hintText: AppStrings.searchPlaceholder,
                    hintStyle: TextStyle(color: AppColors.cream35),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: AppIcons.search(
                        size: 16,
                        color: AppColors.cream40,
                      ),
                    ),
                    filled: true,
                    fillColor: AppColors.white5,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.white10),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppColors.white10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.gold50),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  style: const TextStyle(color: AppColors.cream),
                ),
              ),
              Expanded(
                child: searchAsync.when(
                  loading: () => const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.gold,
                      ),
                    ),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Couldn\'t search places. Check your connection and retry.',
                      style: TextStyle(color: AppColors.cream45),
                    ),
                  ),
                  data: (items) {
                    if (_controller.text.trim().length < 3) {
                      return _buildQuickCities();
                    }
                    if (items.isEmpty) {
                      return Center(
                        child: Text(
                          AppStrings.noMatches,
                          style: TextStyle(color: AppColors.cream45),
                        ),
                      );
                    }
                    return _buildSuggestions(items);
                  },
                ),
              ),
              // Bottom "Use my location" button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: _onUseLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldSoft],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcons.locate(size: 20, color: AppColors.night),
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.useMyLocation,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.night,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCities() {
    final cities = [
      ('Makkah', 21.4225, 39.8262),
      ('Madinah', 24.5247, 39.5692),
      ('Istanbul', 41.0082, 28.9784),
      ('Cairo', 30.0444, 31.2357),
      ('Dubai', 25.2048, 55.2708),
      ('London', 51.5074, -0.1278),
      ('New York', 40.7128, -74.006),
      ('Jakarta', -6.2088, 106.8456),
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              AppStrings.popularCities.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: AppColors.cream40,
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 3.5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: cities.length,
              itemBuilder: (_, i) {
                final (name, lat, lon) = cities[i];
                return GestureDetector(
                  onTap: () => _onSelect(
                    LocationInfo(
                      lat: lat,
                      lon: lon,
                      label: name,
                      source: LocationSource.search,
                    ),
                  ),

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.white8),
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.whiteOpacity3,
                    ),
                    child: Row(
                      children: [
                        AppIcons.pin(size: 14, color: AppColors.gold80),
                        const SizedBox(width: 8),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.cream80,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(List<PlaceSuggestion> items) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final it = items[i];
        final isActive = i == _activeIndex;
        return GestureDetector(
          onTap: () {
            setState(() {
              _activeIndex = i;
            });
            _onSelect(
              LocationInfo(
                lat: it.lat,
                lon: it.lon,
                label: it.label,
                sublabel: it.sublabel,
                source: LocationSource.search,
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            margin: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: isActive ? AppColors.gold25 : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.white5,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.white10),
                  ),
                  child: Center(
                    child: AppIcons.pin(size: 16, color: AppColors.gold80),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        it.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.cream,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (it.sublabel != null)
                        Text(
                          it.sublabel!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.cream45,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
