import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/share_service.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_mark.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/setting_tile.dart';

/// About screen: version, purpose, attributions and open-source licences.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final version =
        ref.watch(appVersionProvider).asData?.value ?? kAppVersionFallback;

    return SalatSubPage(
      title: 'About Salat',
      subtitle: 'Version $version',
      child: ListView(
        key: const ValueKey('about-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          SalatCard(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              children: [
                const SalatMark(size: 74),
                const SizedBox(height: 14),
                Text(
                  kAppName,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'مواقيت الصلاة',
                  textDirection: TextDirection.rtl,
                  style: AppTypography.arabic(size: 24, color: p.gold),
                ),
                const SizedBox(height: 8),
                Text(
                  kAppTagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                StatusPill(
                  label: 'Version $version',
                  icon: Icons.sell_outlined,
                  background: p.surfaceAlt,
                  foreground: p.textSecondary,
                  border: p.border,
                ),
                const SizedBox(height: 14),
                Text(
                  'A calm, private prayer companion: accurate prayer times, a '
                  'true-north Qibla compass, local prayer reminders and a Hijri '
                  'calendar — all working fully offline, with no account and '
                  'no tracking.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel(label: 'WHAT’S INSIDE'),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: const [
                _AboutFeature(
                  icon: Icons.schedule_rounded,
                  title: 'Prayer times & monthly timetable',
                  description:
                      '17 calculation methods, Asr juristic method, '
                      'high-latitude rules, per-prayer minute adjustments and '
                      'shareable timetables.',
                ),
                SettingDivider(),
                _AboutFeature(
                  icon: Icons.notifications_active_outlined,
                  title: 'Local prayer reminders',
                  description:
                      'Per-prayer enable, at-time or before-prayer timing, and '
                      'sound, vibrate or silent styles.',
                ),
                SettingDivider(),
                _AboutFeature(
                  icon: Icons.explore_rounded,
                  title: 'Qibla compass',
                  description:
                      'Great-circle bearing with true-north correction, '
                      'calibration guidance and a compass-free fallback.',
                ),
                SettingDivider(),
                _AboutFeature(
                  icon: Icons.calendar_month_rounded,
                  title: 'Islamic calendar',
                  description:
                      'Umm al-Qura Hijri dates, key Islamic occasions and a '
                      '−2…+2 day moon-sighting adjustment.',
                ),
                SettingDivider(),
                _AboutFeature(
                  icon: Icons.bookmarks_outlined,
                  title: 'Saved locations & offline city search',
                  description:
                      'Over 31,000 cities bundled in the app for instant '
                      'search with no internet connection.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel(label: 'CREDITS & LICENCES'),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: [
                const _AttributionTile(
                  icon: Icons.location_city_rounded,
                  title: 'City data — GeoNames',
                  body: kGeoNamesAttribution,
                ),
                const SettingDivider(),
                const _AttributionTile(
                  icon: Icons.calculate_outlined,
                  title: 'Prayer time engine — prayer_time_plus',
                  body: kEngineAttribution,
                ),
                const SettingDivider(),
                const _AttributionTile(
                  icon: Icons.translate_rounded,
                  title: 'Typography — Plus Jakarta Sans, Space Grotesk, Amiri',
                  body: kFontsAttribution,
                ),
                const SettingDivider(),
                const _AttributionTile(
                  icon: Icons.event_note_outlined,
                  title: 'Hijri calendar — Umm al-Qura',
                  body:
                      'Hijri conversions use the Umm al-Qura calendar via the '
                      'open-source hijri package. Dates are calendar estimates '
                      'and may differ from local moon sighting.',
                ),
                const SettingDivider(),
                const _AttributionTile(
                  icon: Icons.explore_outlined,
                  title: 'Qibla & magnetic declination',
                  body:
                      'Bearing uses the great-circle formula to the Kaaba at '
                      '21.4225°N, 39.8262°E. True-north correction uses the '
                      'World Magnetic Model bundled in true_compass.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel(label: 'OPEN-SOURCE LICENCES'),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: SettingTile(
              key: const ValueKey('about-licenses-tile'),
              icon: Icons.description_outlined,
              title: 'Third-party licences',
              subtitle: 'Flutter packages, fonts and data attributions',
              onTap: () => showLicensePage(
                context: context,
                applicationName: kAppName,
                applicationVersion: version,
                applicationLegalese:
                    'Made with care for the ummah. Salat is offline-first and '
                    'collects no personal data.',
              ),
            ),
          ),
          const SizedBox(height: 18),
          SalatCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A note on accuracy',
                  style: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Prayer times are calculated from astronomical formulae and '
                  'your chosen convention. They are estimates and can differ '
                  'by a minute or two from your local mosque. For congregational '
                  'prayers, follow your mosque’s timetable. The Qibla compass '
                  'depends on device sensors and should be verified locally '
                  'where precision matters.',
                  style: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Made for iPhone and Android · works offline',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: p.textMuted,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: p.textMuted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _AboutFeature extends StatelessWidget {
  const _AboutFeature({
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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

class _AttributionTile extends StatelessWidget {
  const _AttributionTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: p.gold),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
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
