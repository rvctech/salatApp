import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';
import '../../prayer_times/domain/calculation_method.dart';
import '../application/settings_providers.dart';

/// Explains how Salat derives prayer times, the Qibla, Hijri dates and
/// reminders. Everything described here happens on-device.
class MethodologyScreen extends ConsumerWidget {
  const MethodologyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final activeMethod = calculationMethodById(settings.calculation.methodId);

    return SalatSubPage(
      title: 'Calculation methodology',
      subtitle: 'How times, Qibla, calendar and reminders are derived',
      child: ListView(
        key: const ValueKey('methodology-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          const InlineNotice(
            key: ValueKey('methodology-summary'),
            icon: Icons.offline_bolt_outlined,
            title: 'Everything is computed on your device',
            message:
                'Salat does not call a prayer-time web service. Solar '
                'positions, prayer times, the Qibla bearing, Hijri dates and '
                'notification schedules are all produced locally from bundled '
                'data and open algorithms.',
          ),
          const SizedBox(height: 16),
          _MethodSection(
            title: 'Prayer times',
            icon: Icons.schedule_rounded,
            children: [
              _paragraph(
                context,
                'Times are derived from the sun’s position for your '
                'coordinates and local date using standard astronomical '
                'equations (solar declination, equation of time and hour-angle '
                'trigonometry) from the open-source prayer_time_plus engine. '
                'Dhuhr is computed from solar noon; Sunrise and Maghrib from '
                'the sun’s upper limb at the horizon; Asr from shadow length; '
                'Fajr and Isha from twilight depression angles or a fixed '
                'interval after Maghrib, depending on the method.',
              ),
              _paragraph(
                context,
                'Times are calculated for the active location’s time zone, '
                'including daylight saving where the zone observes it. Your '
                'device’s own time zone does not affect the displayed times.',
              ),
              _paragraph(
                context,
                'A gentle “safety” allowance is included in the engine’s '
                'output (for example for Dhuhr) so times never appear earlier '
                'than the sun’s actual transition. This can make Salat’s Dhuhr '
                'a minute or two later than some printed timetables.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Asr juristic method',
            icon: Icons.wb_cloudy_outlined,
            children: [
              _paragraph(
                context,
                'Standard (the majority position of Shafi’i, Maliki and '
                'Hanbali scholars): Asr begins when an object’s shadow equals '
                'its own length plus the small shadow cast at solar noon.',
              ),
              _paragraph(
                context,
                'Hanafi: Asr begins when the shadow reaches twice the object’s '
                'length plus the noon shadow, producing a later Asr time. Both '
                'are available in Settings → Calculation.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'High-latitude rules',
            icon: Icons.public_rounded,
            children: [
              _paragraph(
                context,
                'Above roughly 48° latitude the sun may not dip far enough '
                'below the horizon for the Fajr or Isha twilight angle, so '
                'those times would be undefined. The high-latitude rule bounds '
                'them using the night length:',
              ),
              _bullet(
                context,
                'Automatic (default): uses the normal angle-based times when '
                'defined, otherwise falls back to one-seventh of the night. '
                'Near the equator it rarely changes anything.',
              ),
              _bullet(
                context,
                'Middle of the night: Fajr and Isha stay within half the night '
                'from Sunrise and Maghrib.',
              ),
              _bullet(
                context,
                'One-seventh of the night: the same idea with a stricter '
                'one-seventh limit.',
              ),
              _bullet(
                context,
                'Angle-based: the night is divided proportionally to the '
                'twilight angle (angle ÷ 60).',
              ),
              _bullet(
                context,
                'None: no estimate is applied; undefined times are shown as '
                'unavailable rather than guessed.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Minute adjustments',
            icon: Icons.tune_rounded,
            children: [
              _paragraph(
                context,
                'Each prayer — and Sunrise — can be shifted by −30 to +30 '
                'minutes in Settings → Prayer adjustments. Adjustments are '
                'applied after calculation to the timetable, the next-prayer '
                'countdown, the monthly table, shared timetables and reminder '
                'scheduling, so every surface stays consistent. They are '
                'included in the local cache key, so adjusted times are never '
                'mixed with unadjusted ones.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Qibla direction',
            icon: Icons.explore_rounded,
            children: [
              _paragraph(
                context,
                'The bearing is the initial heading of the great circle from '
                'your coordinates to the Kaaba ($kKaabaLatitude°N, '
                '$kKaabaLongitude°E), measured clockwise from true north. The '
                'distance is the great-circle distance across the Earth’s '
                'surface. Both use ellipsoid-independent spherical formulae, '
                'which are accurate to a fraction of a degree for this '
                'purpose.',
              ),
              _paragraph(
                context,
                'The compass shows true heading by combining the device’s '
                'magnetometer with an offline World Magnetic Model '
                'declination for your position. Where true-north correction '
                'is unavailable, the reading uses magnetic north and the '
                'screen says so. A compass is only an aid — verify with your '
                'local mosque where precision matters.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Hijri calendar',
            icon: Icons.calendar_month_rounded,
            children: [
              _paragraph(
                context,
                'Hijri dates use the Umm al-Qura calendar table (1356–1500 '
                'AH), shifted by your chosen adjustment of −2 to +2 days. A '
                'positive adjustment advances the Hijri date, which moves '
                'Islamic occasions such as Ramadan and Eid earlier on the '
                'Gregorian calendar. Local moon-sighting practice can still '
                'differ by a day or more: highlighted dates are estimates, not '
                'a declaration of sighting.',
              ),
              _paragraph(
                context,
                'Highlighted occasions include the Islamic New Year, Ashura, '
                'Mawlid (12 Rabi’ al-Awwal), Isra’ and Mi’raj, Mid-Sha’ban, '
                'the start of Ramadan, Laylat al-Qadr (27 Ramadan), Eid '
                'al-Fitr, the Day of Arafah and Eid al-Adha. Some communities '
                'observe certain occasions on different dates or not at all.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Prayer reminders',
            icon: Icons.notifications_active_outlined,
            children: [
              _paragraph(
                context,
                'For every enabled prayer, Salat computes a reminder time of '
                'prayer time minus your chosen lead (0, 5, 10, 15, 30 or 60 '
                'minutes). Reminders are scheduled for the next '
                '$kNotificationHorizonDays days — at most 50 pending '
                'notifications, safely below the platform limits — and are '
                'refreshed when settings change, when the day rolls over and '
                'when the app resumes.',
              ),
              _paragraph(
                context,
                'Each refresh first cancels every pending reminder and then '
                'schedules the new plan with deterministic IDs (one per date '
                'and prayer), so overlapping refreshes can never produce '
                'duplicates. Reminders that would fire within '
                '${kNotificationScheduleLead.inSeconds} seconds are skipped to '
                'avoid late or duplicate alerts. Reminders are delivered as '
                'local notifications. Reminders with the Sound style play your '
                'chosen alert sound: a synthesised two-note ping, the short '
                'adhan (the opening takbir, “Allahu akbar, Allahu akbar”) or '
                'the full adhan — all bundled offline with the app.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MethodSection(
            title: 'Validation & limitations',
            icon: Icons.fact_check_outlined,
            children: [
              _paragraph(
                context,
                'The engine is checked in automated tests against published '
                'reference timetables for cities across Africa, Europe, the '
                'Middle East, South and Southeast Asia and North America, '
                'matching within a couple of minutes. Correction fixtures are '
                'computed offline so the test suite never needs the internet.',
              ),
              _paragraph(
                context,
                'Calculated times can still differ by a minute or two from '
                'your local mosque due to rounding, safety margins, local '
                'conventions or adjustments. Where they differ, follow your '
                'local mosque and fine-tune Salat with the method selector '
                'and minute adjustments.',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              'ALL CALCULATION METHODS IN SALAT',
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.textMuted,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                fontSize: 11,
              ),
            ),
          ),
          SalatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            borderRadius: 22,
            child: Column(
              children: [
                for (var i = 0; i < kCalculationMethods.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: p.divider, indent: 16),
                  _MethodRow(
                    method: kCalculationMethods[i],
                    active: kCalculationMethods[i].id == activeMethod.id,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$kEngineAttribution $kFontsAttribution',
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

  Widget _paragraph(BuildContext context, String text) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: p.textSecondary,
          fontSize: 12.8,
          height: 1.52,
        ),
      ),
    );
  }

  Widget _bullet(BuildContext context, String text) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7, left: 2, right: 9),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.textSecondary,
                fontSize: 12.8,
                height: 1.48,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodSection extends StatelessWidget {
  const _MethodSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: p.isDark ? 0.15 : 0.17),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: p.gold),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ...children,
        ],
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({required this.method, required this.active});

  final CalculationMethodOption method;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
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
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? (p.isDark ? p.gold : p.accent)
                              : p.textPrimary,
                        ),
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: p.isDark ? p.gold : p.accent,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  method.organization,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            method.fajrIshaSummary,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: context.fonts.bodyFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
