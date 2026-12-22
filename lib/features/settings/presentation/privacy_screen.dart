import '../../../shared/widgets/localized_text.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/salat_sub_page.dart';
import '../../../shared/widgets/state_views.dart';

/// Plain-language privacy explanation. Kept static because nothing in Salat
/// sends user data anywhere.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return SalatSubPage(
      title: 'Privacy',
      subtitle: 'Your worship stays between you and your Lord',
      child: ListView(
        key: const ValueKey('privacy-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
        children: [
          const InlineNotice(
            key: ValueKey('privacy-summary'),
            icon: Icons.lock_outline_rounded,
            title: 'The short version',
            message:
                'Salat has no account, no ads, no analytics and no tracking. '
                'It does not need an internet connection to work. Your '
                'location, settings and reminders stay on your device.',
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'What Salat stores on your device',
            icon: Icons.phone_android_rounded,
            points: const [
              'Your chosen location (coordinates, city name and time zone), '
                  'including any saved locations.',
              'Calculation preferences, appearance settings, Hijri adjustment '
                  'and reminder settings.',
              'A local cache of previously calculated prayer times so the '
                  'timetable opens instantly.',
              'Scheduled reminder details kept by the operating system so '
                  'notifications can fire at prayer time.',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: 'Location',
            icon: Icons.location_on_outlined,
            points: const [
              'Device location is requested only when you tap “Use my '
                  'location”. Salat asks for a single position fix at that '
                  'moment.',
              'Coordinates are used on-device to calculate prayer times, the '
                  'Qibla bearing and the magnetic declination for your compass. '
                  'They are never sent to a server.',
              'If you decline, nothing breaks: search the bundled city list '
                  'offline or keep the default location.',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: 'Notifications',
            icon: Icons.notifications_none_rounded,
            points: const [
              'Notification permission is requested only after you choose to '
                  'turn reminders on — never on first launch without context.',
              'Reminders are scheduled locally by the operating system. No '
                  'push server or account is involved.',
              'You can switch reminders off at any time, which cancels every '
                  'pending notification.',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: 'Network connections',
            icon: Icons.cloud_off_rounded,
            points: const [
              'Prayer times, city search, the Hijri calendar, the Qibla '
                  'bearing and reminder scheduling all run entirely offline.',
              'Salat checks whether a network connection exists only so it '
                  'can show an informational “You’re offline” note. That check '
                  'does not transmit any personal data.',
              'Sharing a timetable opens your phone’s share sheet and only '
                  'sends the text you choose to share to the app you pick.',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: 'Data we never collect',
            icon: Icons.block_rounded,
            points: const [
              'No name, email address, phone number or account.',
              'No advertising identifier, analytics events or crash reports '
                  'containing personal data.',
              'No location history. Salat keeps only your current selection '
                  'and locations you explicitly saved.',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: 'Removing your data',
            icon: Icons.delete_outline_rounded,
            points: const [
              'You can remove saved locations inside Settings → Location.',
              'Clearing the app’s storage or uninstalling Salat deletes every '
                  'setting, cached timetable and saved location from your '
                  'device.',
            ],
          ),
          const SizedBox(height: 16),
          SalatCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bundled content & third parties',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'The offline city database is derived from GeoNames under '
                  'CC BY 4.0. Fonts are bundled under the SIL Open Font '
                  'License 1.1. Prayer times are calculated with the '
                  'open-source prayer_time_plus engine. Including these '
                  'resources in the app does not share any information about '
                  'you with their authors.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  kGeoNamesAttribution,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: p.textMuted,
                    height: 1.45,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'This page describes the app’s current behaviour. If a future '
            'version adds an optional online feature, it will be opt-in and '
            'described here first.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: p.textMuted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.points,
  });

  final String title;
  final IconData icon;
  final List<String> points;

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
              Icon(icon, size: 19, color: p.gold),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          for (var i = 0; i < points.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == points.length - 1 ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, left: 2, right: 9),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.accent,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      points[i],
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                        fontSize: 12.8,
                        height: 1.48,
                      ),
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
