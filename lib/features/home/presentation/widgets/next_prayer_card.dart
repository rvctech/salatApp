import 'dart:math' as math;

import '../../../../shared/widgets/localized_text.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_fonts.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../prayer_times/domain/next_prayer.dart';

/// Hero card on Home showing the next prayer, a live countdown and progress
/// through the current interval. Always rendered on the deep emerald hero
/// gradient in both themes, echoing the reference site's hero panel.
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.next,
    required this.now,
    required this.use24Hour,
  });

  final NextPrayerInfo next;
  final DateTime now;
  final bool use24Hour;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final remaining = next.remainingFrom(now);
    final progress = next.progressAt(now);
    final clock = formatClock(next.time, use24Hour: use24Hour);
    final previousLabel = next.previousPrayer == null
        ? 'Earlier'
        : next.previousPrayer!.displayName;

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
          borderRadius: BorderRadius.circular(28),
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
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: p.heroAccent.withValues(alpha: 0.35),
                          ),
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
                              next.isTomorrow
                                  ? 'NEXT PRAYER · TOMORROW'
                                  : 'NEXT PRAYER',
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
                      ),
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
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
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
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 17,
                              color: p.heroAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              clock,
                              key: const ValueKey('next-prayer-time'),
                              style: TextStyle(
                                fontFamily: context.fonts.displayFamily,
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: p.heroText,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                                  fontSize: 40,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4,
                                  height: 1.05,
                                  color: p.heroAccent,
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
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              next.isTomorrow ? 'Tomorrow' : 'Today',
                              style: TextStyle(
                                fontFamily: context.fonts.displayFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: p.heroText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'until ${next.prayer.displayName}',
                              style: TextStyle(
                                fontFamily: context.fonts.bodyFamily,
                                fontSize: 12,
                                color: p.heroMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      key: const ValueKey('next-prayer-progress'),
                      value: progress,
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.13),
                      color: p.heroAccent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$previousLabel ${formatClock(next.previousTime, use24Hour: use24Hour)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: context.fonts.bodyFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: p.heroMuted.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      Text(
                        '${next.prayer.displayName} $clock',
                        style: TextStyle(
                          fontFamily: context.fonts.bodyFamily,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.heroMuted,
                        ),
                      ),
                    ],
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
