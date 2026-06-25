import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/calculation_methods.dart';
import '../../../data/models/app_settings.dart';
import '../../../widgets/icons/app_icons.dart';
import '../../../widgets/segmented_control.dart';
import '../../home/providers/location_provider.dart';
import '../../home/providers/prayer_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: AppColors.night.withValues(alpha: 0.9),
        title: const Text(AppStrings.settings),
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
          child: settingsAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
            error: (e, _) => Center(
              child: Text(
                'Failed to load settings',
                style: TextStyle(color: AppColors.cream55),
              ),
            ),
            data: (settings) => _buildSettings(context, ref, settings),
          ),
        ),
      ),
    );
  }

  Widget _buildSettings(
      BuildContext context, WidgetRef ref, AppSettings settings) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Calculation method
          _sectionLabel(AppStrings.calculationMethod),
          const SizedBox(height: 8),
          _methodDropdown(context, ref, settings),
          const SizedBox(height: 24),

          // Asr calculation
          _sectionLabel(AppStrings.asrCalculation),
          const SizedBox(height: 8),
          SegmentedControl<int>(
            value: settings.school,
            options: [
              (value: 0, label: AppStrings.standardShafi),
              (value: 1, label: AppStrings.hanafi),
            ],
            onChanged: (v) => _updateSettings(context, ref, settings.copyWith(school: v)),
          ),
          const SizedBox(height: 24),

          // Time format
          _sectionLabel(AppStrings.timeFormat),
          const SizedBox(height: 8),
          SegmentedControl<String>(
            value: settings.h12 ? '12' : '24',
            options: [
              (value: '12', label: AppStrings.hour12),
              (value: '24', label: AppStrings.hour24),
            ],
            onChanged: (v) =>
                _updateSettings(context, ref, settings.copyWith(h12: v == '12')),
          ),
          const SizedBox(height: 24),

          // Hijri date adjustment
          _sectionLabel('Hijri date adjustment'),
          const SizedBox(height: 8),
          _hijriAdjuster(context, ref, settings),
          const SizedBox(height: 24),

          // Info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.whiteOpacity3,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              AppStrings.methodsInfo,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.cream40,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: AppColors.cream50,
      ),
    );
  }

  Widget _methodDropdown(BuildContext context, WidgetRef ref, AppSettings settings) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white10),
        borderRadius: BorderRadius.circular(12),
        color: AppColors.white5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: settings.method,
          dropdownColor: AppColors.night,
          isExpanded: true,
          style: const TextStyle(color: AppColors.cream, fontSize: 14),
          items: prayerMethods.map((m) {
            return DropdownMenuItem<int>(
              value: m.id,
              child: Text('${m.name} — ${m.region}'),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) {
              _updateSettings(context, ref, settings.copyWith(method: v));
            }
          },
        ),
      ),
    );
  }

  Widget _hijriAdjuster(BuildContext context, WidgetRef ref, AppSettings settings) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white10),
        borderRadius: BorderRadius.circular(12),
        color: AppColors.white5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Adjust date',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.cream,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  settings.hijriOffset == 0
                      ? 'No adjustment'
                      : '${settings.hijriOffset > 0 ? '+' : ''}${settings.hijriOffset} day${settings.hijriOffset.abs() == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.cream50,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              _offsetButton(
                Icons.remove,
                () {
                  if (settings.hijriOffset > -5) {
                    _updateSettings(
                      context,
                      ref,
                      settings.copyWith(hijriOffset: settings.hijriOffset - 1),
                    );
                  }
                },
                settings.hijriOffset <= -5,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.white5,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.white10),
                ),
                child: Text(
                  '${settings.hijriOffset}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cream,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _offsetButton(
                Icons.add,
                () {
                  if (settings.hijriOffset < 5) {
                    _updateSettings(
                      context,
                      ref,
                      settings.copyWith(hijriOffset: settings.hijriOffset + 1),
                    );
                  }
                },
                settings.hijriOffset >= 5,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _offsetButton(IconData icon, VoidCallback onTap, bool disabled) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: disabled ? AppColors.white5 : AppColors.gold25,
          border: Border.all(
            color: disabled ? AppColors.white5 : AppColors.gold25,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: disabled ? AppColors.cream20 : AppColors.gold,
        ),
      ),
    );
  }

  Future<void> _updateSettings(
      BuildContext context, WidgetRef ref, AppSettings newSettings) async {
    await ref.read(settingsProvider.notifier).update(newSettings);
    if (!context.mounted) return;
    final location = ref.read(locationProvider).valueOrNull;
    if (location != null) {
      ref.read(prayerProvider.notifier).fetch(
            location: location,
            settings: newSettings,
          );
    }
  }
}
