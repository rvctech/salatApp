import 'dart:async';

import '../../../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/main_shell.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_fonts.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/haptics_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/utils/angle_math.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/qibla.dart';
import '../../../shared/models/saved_location.dart';
import '../../../shared/widgets/salat_background.dart';
import '../../../shared/widgets/salat_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../location/application/location_controller.dart';
import '../../settings/application/settings_providers.dart';
import '../application/qibla_providers.dart';
import '../data/compass_service.dart';
import 'widgets/qibla_dial.dart';

/// Qibla compass with calibration guidance and a compass-free fallback.
class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});

  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen>
    with WidgetsBindingObserver {
  CompassAvailabilityStatus? _availability;
  StreamSubscription<CompassReading>? _subscription;
  CompassReading? _reading;
  double _continuousHeading = 0;
  bool _checking = false;
  String? _sensorError;

  /// Alignment feedback: vibrate + ping once when the phone turns to face the
  /// Qibla. Re-arms only after turning clearly away (tolerance + hysteresis),
  /// so holding the phone steady gives a single cue rather than a repeating
  /// ping.
  bool _alignedArmed = true;

  /// The compass (and its alignment ping/vibration) must only run while
  /// this tab is the visible one. The shell keeps hidden branches alive in
  /// an IndexedStack, so without this gate the subscription survives tab
  /// switches and keeps beeping from other screens.
  bool _branchVisible = true;
  bool _appResumed = true;

  bool get _effectiveVisible => _branchVisible && _appResumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(_initCompass);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        ShellBranchScope.of(context) == ShellBranchScope.qiblaBranchIndex;
    if (visible != _branchVisible) {
      _branchVisible = visible;
      _syncListening();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed != _appResumed) {
      _appResumed = resumed;
      _syncListening();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  /// Starts listening when visible and available, otherwise pauses. On
  /// pause the ping is also disarmed, so returning to the tab while already
  /// facing the Qibla does not beep until the phone is turned clearly away
  /// and back.
  void _syncListening() {
    if (!_effectiveVisible) {
      _pauseListening();
    } else if (_availability == CompassAvailabilityStatus.available &&
        _subscription == null) {
      _startListening();
    }
  }

  void _pauseListening() {
    if (_subscription != null) {
      _alignedArmed = false;
      unawaited(_subscription!.cancel());
      _subscription = null;
    }
  }

  Future<void> _initCompass() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _sensorError = null;
    });
    final service = ref.read(compassServiceProvider);
    final location = ref.read(activeLocationProvider);
    service.setLocation(
      latitude: location.latitude,
      longitude: location.longitude,
    );
    CompassAvailabilityStatus status;
    try {
      status = await service.checkAvailability();
    } catch (_) {
      status = CompassAvailabilityStatus.unknown;
    }
    if (!mounted) return;
    setState(() {
      _availability = status;
      _checking = false;
    });
    _syncListening();
  }

  Future<void> _requestPermission() async {
    setState(() {
      _checking = true;
      _sensorError = null;
    });
    final service = ref.read(compassServiceProvider);
    CompassAvailabilityStatus status;
    try {
      status = await service.requestPermission();
    } catch (_) {
      status = CompassAvailabilityStatus.unknown;
    }
    if (!mounted) return;
    setState(() {
      _availability = status;
      _checking = false;
    });
    _syncListening();
  }

  void _startListening() {
    if (!_effectiveVisible) return;
    _subscription?.cancel();
    final service = ref.read(compassServiceProvider);
    try {
      _subscription = service.headings().listen(
        (reading) {
          // Defence in depth: never ping, vibrate or repaint while this
          // tab is hidden, even if a sample was already in flight when
          // the subscription was cancelled.
          if (!mounted || !_effectiveVisible) return;
          final bearing = ref.read(qiblaBearingProvider);
          final nextHeading = _continuousHeading +
              shortestAngleDelta(_continuousHeading, reading.bestHeading);
          final delta = shortestAngleDelta(nextHeading, bearing).abs();
          const tolerance = QiblaDialPainter.alignmentTolerance;
          if (!reading.needsCalibration) {
            if (delta > tolerance + 3) _alignedArmed = true;
            if (delta <= tolerance && _alignedArmed) {
              _alignedArmed = false;
              // Vibrate and play the gentle ping as feedback on alignment.
              unawaited(ref.read(hapticsServiceProvider).qiblaAligned());
              unawaited(ref.read(soundServiceProvider).playPing());
            }
          }
          setState(() {
            _reading = reading;
            _continuousHeading = nextHeading;
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _sensorError =
                'The compass sensor stopped sending readings. You can retry '
                'or use the bearing below.';
            _availability = CompassAvailabilityStatus.unknown;
          });
        },
        cancelOnError: false,
      );
    } catch (_) {
      setState(() {
        _sensorError =
            'The compass sensor could not be started on this device. You can '
            'still use the calculated bearing below.';
        _availability = CompassAvailabilityStatus.unknown;
      });
    }
  }

  Future<void> _openSystemSettings() async {
    await ref.read(locationServiceProvider).openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final location = ref.watch(activeLocationProvider);
    final bearing = ref.watch(qiblaBearingProvider);
    final distanceKm = ref.watch(qiblaDistanceProvider);

    // Keep the compass declination model in sync when the active location
    // changes (for example after returning from the city picker).
    ref.listen<SavedLocation>(activeLocationProvider, (previous, next) {
      ref
          .read(compassServiceProvider)
          .setLocation(latitude: next.latitude, longitude: next.longitude);
    });

    final availability = _availability;
    final isLive = availability == CompassAvailabilityStatus.available;
    final reading = _reading;
    final hasReading = isLive && reading != null;
    final heading = hasReading
        ? normalizeDegrees(_continuousHeading)
        : (isLive ? 0.0 : 0.0);
    final deltaToQibla = shortestAngleDelta(heading, bearing);
    final aligned = hasReading && deltaToQibla.abs() <= QiblaDialPainter.alignmentTolerance;
    final needsCalibration = hasReading && reading.needsCalibration;
    final directionWords = qiblaDirectionWords(bearing);

    return SalatBackground(
      child: ListView(
        key: const ValueKey('qibla-scroll'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Qibla',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${location.fullName} · ${formatKilometres(distanceKm)} to the Kaaba',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: p.isDark ? 0.14 : 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.explore_rounded, color: p.gold, size: 23),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_sensorError != null) ...[
            InlineNotice(
              key: const ValueKey('qibla-sensor-error'),
              icon: Icons.sensors_off_rounded,
              color: p.warning,
              title: 'Compass interrupted',
              message: _sensorError!,
            ),
            const SizedBox(height: 10),
          ],
          if (isLive && reading != null && !reading.hasTrueNorth) ...[
            InlineNotice(
              key: const ValueKey('qibla-magnetic-notice'),
              icon: Icons.explore_outlined,
              color: p.accent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              message:
                  'Showing magnetic north (true-north correction is not '
                  'available at this position). The Qibla pointer follows the '
                  'magnetic heading, which can differ by a few degrees.',
            ),
            const SizedBox(height: 10),
          ],
          if (needsCalibration) ...[
            InlineNotice(
              key: const ValueKey('qibla-calibration-banner'),
              icon: Icons.screen_rotation_alt_rounded,
              color: p.warning,
              title: 'Compass needs calibration',
              message:
                  'Sensor accuracy is ${reading.accuracy.label.toLowerCase()}. '
                  'Move your phone in a figure-eight pattern a few times, away '
                  'from metal and electronics, before trusting the needle.',
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.maxWidth.clamp(200.0, 330.0);
                return SizedBox(
                  key: const ValueKey('qibla-dial'),
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: _continuousHeading),
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        builder: (context, animatedHeading, _) {
                          return Semantics(
                            label:
                                'Qibla compass. Qibla bearing '
                                '${formatBearing(bearing)} '
                                '${cardinalDirection8(bearing)}'
                                '${hasReading ? ', phone heading ${heading.round()} degrees' : ', compass unavailable, north-up reference'}.',
                            child: CustomPaint(
                              size: Size.square(size),
                              painter: QiblaDialPainter(
                                heading: animatedHeading,
                                qiblaBearing: bearing,
                                palette: p,
                                isLive: hasReading,
                                aligned: aligned,
                                displayFamily: context.fonts.displayFamily,
                              ),
                            ),
                          );
                        },
                      ),
                      if (availability == null)
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border),
                          ),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: p.primary,
                          ),
                        ),
                      if (!hasReading && availability != null)
                        Positioned(
                          bottom: size * 0.20,
                          child: StatusPill(
                            label: 'North-up reference',
                            icon: Icons.arrow_upward_rounded,
                            background: p.surface,
                            foreground: p.textSecondary,
                            border: p.border,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          // Bearing readout card.
          SalatCard(
            key: const ValueKey('qibla-bearing-card'),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      formatBearing(bearing),
                      key: const ValueKey('qibla-bearing-text'),
                      style: TextStyle(
                        fontFamily: context.fonts.displayFamily,
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                        color: p.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                    const SizedBox(width: 10),
                    StatusPill(
                      label:
                          '${cardinalDirection8(bearing)} · ${cardinalDirection16(bearing)}',
                      icon: Icons.navigation_rounded,
                      background: p.goldSoft,
                      foreground: p.goldInk,
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'QIBLA BEARING',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: p.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'from true north',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: p.divider),
                const SizedBox(height: 12),
                if (hasReading) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FACING',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 9.5,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w700,
                                color: p.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${heading.round() % 360}° ${cardinalDirection16(heading)}',
                              key: const ValueKey('qibla-heading-text'),
                              style: TextStyle(
                                fontFamily: context.fonts.displayFamily,
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              aligned
                                  ? 'Facing the Qibla'
                                  : turnInstruction(
                                      heading: heading,
                                      target: bearing,
                                      tolerance:
                                          QiblaDialPainter.alignmentTolerance,
                                    ),
                              key: const ValueKey('qibla-turn-instruction'),
                              textAlign: TextAlign.right,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: aligned
                                    ? p.success
                                    : (p.isDark ? p.gold : p.accent),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              needsCalibration
                                  ? 'Recalibrate for a dependable reading'
                                  : reading.accuracy.label,
                              textAlign: TextAlign.right,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: needsCalibration
                                    ? p.warning
                                    : p.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'The Qibla is $directionWords from true north.',
                    key: const ValueKey('qibla-fallback-direction'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Face ${formatBearing(bearing)} clockwise from true north '
                    '(${cardinalDirection8(bearing)}). The dial above is drawn '
                    'north-up: hold the phone flat and imagine which way the '
                    'gold marker points around you.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Sensor state card.
          if (availability == null)
            const SalatCard(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: LoadingView(message: 'Checking compass sensor…'),
            )
          else if (availability == CompassAvailabilityStatus.available &&
              !hasReading)
            const InlineNotice(
              key: ValueKey('qibla-waiting'),
              icon: Icons.screen_rotation_rounded,
              message:
                  'Hold your phone flat and move it gently in a figure-eight '
                  'to get a compass reading.',
            )
          else if (availability == CompassAvailabilityStatus.permissionRequired)
            SalatCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Allow compass access',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your device asks for sensor access before the compass can '
                    'show which way you are facing. The bearing above works '
                    'without it.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                      height: 1.42,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('qibla-enable-sensor'),
                    onPressed: _checking ? null : _requestPermission,
                    icon: const Icon(Icons.explore_rounded, size: 19),
                    label: const Text('Enable compass'),
                  ),
                ],
              ),
            )
          else if (availability ==
              CompassAvailabilityStatus.permissionDenied)
            InlineNotice(
              key: const ValueKey('qibla-fallback-card'),
              icon: Icons.lock_outline_rounded,
              color: p.warning,
              title: 'Compass permission is blocked',
              message:
                  'You can keep using the calculated bearing above, or allow '
                  'sensor access in system settings and check again.',
              action: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    onPressed: _checking ? null : _initCompass,
                    child: const Text('Check again'),
                  ),
                  TextButton(
                    onPressed: _openSystemSettings,
                    child: const Text('Open settings'),
                  ),
                ],
              ),
            )
          else if (!isLive)
            SalatCard(
              key: const ValueKey('qibla-fallback-card'),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.sensors_off_rounded, color: p.warning, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          availability == CompassAvailabilityStatus.noSensor
                              ? 'No compass sensor on this device'
                              : 'Compass is not available right now',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'No problem — you can still find the Qibla from the '
                    'bearing above. A compass sensor may be missing on some '
                    'devices or unavailable inside emulators. Use the '
                    'north-up reference or your phone’s compass app, and check '
                    'with your local mosque when precision matters.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('qibla-retry-sensor'),
                    onPressed: _checking ? null : _initCompass,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Check sensor again'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          // Calibration and interference guidance, always available.
          SalatCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tips_and_updates_outlined, size: 19, color: p.accent),
                    const SizedBox(width: 8),
                    Text(
                      'For best accuracy',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _TipRow(
                  icon: Icons.screen_rotation_alt_rounded,
                  text:
                      'Move your phone in a figure-eight pattern several times '
                      'to recalibrate the compass.',
                ),
                const _TipRow(
                  icon: Icons.phone_android_rounded,
                  text:
                      'Hold the phone flat. Remove magnetic cases, car mounts '
                      'and metal clips.',
                ),
                const _TipRow(
                  icon: Icons.speaker_rounded,
                  text:
                      'Keep away from speakers, magnets, laptops and other '
                      'electronics — they distort magnetic readings.',
                ),
                const _TipRow(
                  icon: Icons.place_outlined,
                  text:
                      'Sensor accuracy varies by device. Near metal or '
                      'reinforced concrete, verify with the local Qibla '
                      'direction.',
                ),
                const _TipRow(
                  key: ValueKey('qibla-feedback-tip'),
                  icon: Icons.vibration_rounded,
                  text:
                      'While this screen is open, when you turn to face the '
                      'Qibla Salat vibrates once and plays a soft ping. You will '
                      'hear it again only after turning away and back — it never '
                      'sounds from another screen.',
                ),
                const SizedBox(height: 6),
                Text(
                  'The bearing is the great-circle direction from your '
                  'coordinates to the Kaaba at $kKaabaLatitude°N, '
                  '$kKaabaLongitude°E. True-north correction uses the offline '
                  'World Magnetic Model.',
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
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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
                height: 1.42,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
