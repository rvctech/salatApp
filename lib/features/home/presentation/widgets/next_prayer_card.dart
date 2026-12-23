import 'dart:math' as math;

import '../../../../shared/widgets/localized_text.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../prayer_times/domain/next_prayer.dart';
import '../../../prayer_times/domain/prayer.dart';

/// One point on the hero's sun-arc: a prayer and its time today.
typedef DayPrayerPoint = ({Prayer prayer, DateTime time});

/// Hero card on Home showing the next prayer, a live countdown and the
/// sun's path through the day. Always rendered on the deep emerald hero
/// gradient in both themes, echoing the reference site's hero panel.
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.next,
    required this.now,
    required this.use24Hour,
    this.dayPrayers = const [],
  });

  final NextPrayerInfo next;
  final DateTime now;
  final bool use24Hour;

  /// Today's prayers (Fajr…Isha, including Sunrise) for the sun-arc. When
  /// empty the arc falls back to the previous→next interval.
  final List<DayPrayerPoint> dayPrayers;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final remaining = next.remainingFrom(now);
    final clock = formatClock(next.time, use24Hour: use24Hour);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    // Points for the arc, in chronological order.
    final points = <DayPrayerPoint>[...dayPrayers]
      ..sort((a, b) => a.time.compareTo(b.time));
    final arcPoints = points.isEmpty
        ? <DayPrayerPoint>[
            if (next.previousPrayer != null)
              (prayer: next.previousPrayer!, time: next.previousTime),
            (prayer: next.prayer, time: next.time),
          ]
        : points;

    return Semantics(
      container: true,
      label:
          'Next prayer ${next.prayer.displayName} at $clock'
          '${next.isTomorrow ? ' tomorrow' : ''}, '
          '${formatRemainingWords(remaining)} remaining',
      child: Container(
        key: const ValueKey('next-prayer-card'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.heroStart, p.heroEnd],
          ),
          borderRadius: BorderRadius.circular(AppRadius.hero),
          border: Border.all(
            color: p.heroAccent.withValues(alpha: 0.24),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.38 : 0.18),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -70,
              top: -80,
              child: IgnorePointer(
                child: CustomPaint(
                  size: const Size(260, 260),
                  painter: _HeroRingsPainter(
                    color: p.heroAccent.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _NextPill(next: next),
                      const Spacer(),
                      Text(
                        next.prayer.arabicName,
                        style: AppTypography.arabic(
                          size: 25,
                          color: p.heroAccent,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: disableAnimations
                        ? Duration.zero
                        : AppMotion.medium,
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey(
                        'next-${next.prayer.key}-${next.time.millisecondsSinceEpoch}',
                      ),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          next.prayer.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: context.fonts.displayFamily,
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            height: 1.08,
                            letterSpacing: -0.4,
                            color: p.heroText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              clock,
                              key: const ValueKey('next-prayer-time'),
                              style: TextStyle(
                                fontFamily: context.fonts.displayFamily,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                                color: p.heroAccent,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              next.isTomorrow ? 'Tomorrow' : 'Today',
                              style: TextStyle(
                                fontFamily: context.fonts.bodyFamily,
                                fontSize: 13,
                                color: p.heroMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TIME REMAINING',
                              style: TextStyle(
                                fontFamily: context.fonts.bodyFamily,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: p.heroMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatCountdown(remaining),
                                key: const ValueKey('countdown-text'),
                                style: TextStyle(
                                  fontFamily: context.fonts.displayFamily,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                  height: 1.05,
                                  color: p.heroText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          formatRemainingWords(remaining),
                          style: TextStyle(
                            fontFamily: context.fonts.displayFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.heroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SunArc(
                    points: arcPoints,
                    now: now,
                    nextPrayer: next.prayer,
                    use24Hour: use24Hour,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextPill extends StatelessWidget {
  const _NextPill({required this.next});

  final NextPrayerInfo next;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.heroAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: p.heroAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            next.isTomorrow ? 'NEXT PRAYER · TOMORROW' : 'NEXT PRAYER',
            style: TextStyle(
              fontFamily: context.fonts.bodyFamily,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.25,
              color: p.heroAccent,
            ),
          ),
        ],
      ),
    );
  }
}

/// The sun's path through today's prayers: a shallow arc with a tick for
/// each prayer and a dot at the current position, animated between the
/// previous and next prayers.
class _SunArc extends StatelessWidget {
  const _SunArc({
    required this.points,
    required this.now,
    required this.nextPrayer,
    required this.use24Hour,
  });

  final List<DayPrayerPoint> points;
  final DateTime now;
  final Prayer nextPrayer;
  final bool use24Hour;

  double _fractionFor(DateTime moment) {
    if (points.length < 2) return 0;
    final start = points.first.time.millisecondsSinceEpoch;
    final span = points.last.time.millisecondsSinceEpoch - start;
    if (span <= 0) return 0;
    final value = (moment.millisecondsSinceEpoch - start) / span;
    return value.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final progress = _fractionFor(now);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final ticks = [for (final point in points) _fractionFor(point.time)];
    final nextIndex = points.indexWhere((pt) => pt.prayer == nextPrayer);

    return Semantics(
      key: const ValueKey('next-prayer-progress'),
      container: true,
      label:
          'Progress through today\'s prayers, '
          '${(progress * 100).round()} percent',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: progress, end: progress),
              duration: disableAnimations ? Duration.zero : AppMotion.slow,
              curve: Curves.easeOut,
              builder: (context, animated, _) => CustomPaint(
                painter: _SunArcPainter(
                  ticks: ticks,
                  nextIndex: nextIndex < 0 ? null : nextIndex,
                  progress: animated,
                  trackColor: Colors.white.withValues(alpha: 0.18),
                  doneColor: p.heroAccent,
                  sunColor: p.heroAccent,
                ),
              ),
            ),
          ),
          if (points.length >= 2) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${points.first.prayer.displayName} ${formatClock(points.first.time, use24Hour: use24Hour)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: context.fonts.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: p.heroMuted.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                Text(
                  '${points.last.prayer.displayName} ${formatClock(points.last.time, use24Hour: use24Hour)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: context.fonts.bodyFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.heroMuted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SunArcPainter extends CustomPainter {
  const _SunArcPainter({
    required this.ticks,
    required this.nextIndex,
    required this.progress,
    required this.trackColor,
    required this.doneColor,
    required this.sunColor,
  });

  final List<double> ticks;
  final int? nextIndex;
  final double progress;
  final Color trackColor;
  final Color doneColor;
  final Color sunColor;

  Offset _pointOnArc(Size size, double t) {
    final left = Offset(6, size.height - 8);
    final right = Offset(size.width - 6, size.height - 8);
    final control = Offset(size.width / 2, -size.height * 0.55);
    Offset blend(Offset from, Offset to) => Offset(
      from.dx + (to.dx - from.dx) * t,
      from.dy + (to.dy - from.dy) * t,
    );
    return blend(blend(left, control), blend(control, right));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    final path = Path()
      ..moveTo(_pointOnArc(size, 0).dx, _pointOnArc(size, 0).dy);
    const steps = 40;
    for (var i = 1; i <= steps; i++) {
      final pt = _pointOnArc(size, i / steps);
      path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path, track);

    // Completed portion.
    if (progress > 0) {
      final done = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = doneColor;
      final donePath = Path();
      final doneSteps = math.max(1, (progress * steps).round());
      for (var i = 0; i <= doneSteps; i++) {
        final pt = _pointOnArc(size, (i / steps).clamp(0.0, progress));
        if (i == 0) {
          donePath.moveTo(pt.dx, pt.dy);
        } else {
          donePath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(donePath, done);
    }

    // Prayer ticks.
    for (var i = 0; i < ticks.length; i++) {
      final pt = _pointOnArc(size, ticks[i]);
      final isNext = i == nextIndex;
      final isDone = ticks[i] <= progress;
      canvas.drawCircle(
        pt,
        isNext ? 5 : 3,
        Paint()
          ..style = isNext ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 2
          ..color = isNext || isDone ? sunColor : trackColor,
      );
    }

    // Sun.
    final sun = _pointOnArc(size, progress);
    canvas.drawCircle(
      sun,
      11,
      Paint()..color = sunColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(sun, 6, Paint()..color = sunColor);
    canvas.drawCircle(
      sun,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_SunArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.ticks != ticks ||
      oldDelegate.nextIndex != nextIndex ||
      oldDelegate.doneColor != doneColor;
}

class _HeroRingsPainter extends CustomPainter {
  const _HeroRingsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.62, size.height * 0.62);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color;
    canvas.drawCircle(center, size.width * 0.30, paint);
    canvas.drawCircle(center, size.width * 0.42, paint);
    canvas.drawCircle(center, size.width * 0.54, paint);
    // Eight-point geometric star hint.
    final starPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = color.withValues(alpha: color.a * 0.9);
    final radius = size.width * 0.20;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final outerAngle = i * math.pi / 4 - math.pi / 2;
      final innerAngle = outerAngle + math.pi / 8;
      final outer = Offset(
        center.dx + radius * math.cos(outerAngle),
        center.dy + radius * math.sin(outerAngle),
      );
      final inner = Offset(
        center.dx + radius * 0.62 * math.cos(innerAngle),
        center.dy + radius * 0.62 * math.sin(innerAngle),
      );
      if (i == 0) {
        path.moveTo(outer.dx, outer.dy);
      } else {
        path.lineTo(outer.dx, outer.dy);
      }
      path.lineTo(inner.dx, inner.dy);
    }
    path.close();
    canvas.drawPath(path, starPaint);
  }

  @override
  bool shouldRepaint(covariant _HeroRingsPainter oldDelegate) =>
      oldDelegate.color != color;
}
