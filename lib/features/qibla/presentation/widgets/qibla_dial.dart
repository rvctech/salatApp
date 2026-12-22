import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/l10n/app_language.dart';
import '../../../../core/utils/angle_math.dart';

/// Compass dial for the Qibla screen.
///
/// The outer ring of ticks and cardinal letters rotates opposite to the
/// device heading (so North always points to true north relative to the phone)
/// while the Qibla needle and Kaaba marker sit at `qibla − heading`. In
/// fallback mode (no compass) the dial is drawn north-up so the needle shows
/// the bearing relative to true north.
class QiblaDialPainter extends CustomPainter {
  const QiblaDialPainter({
    required this.heading,
    required this.qiblaBearing,
    required this.palette,
    required this.isLive,
    required this.aligned,
    this.displayFamily = 'SpaceGrotesk',
  });

  /// Continuous device heading in degrees (may exceed 0..360 while turning).
  final double heading;
  final double qiblaBearing;
  final SalatPalette palette;

  /// Whether [heading] comes from live sensor data.
  final bool isLive;

  /// True when the device is facing the Qibla within the alignment tolerance.
  final bool aligned;

  /// Font family for the cardinal letters, taken from the active theme style.
  final String displayFamily;

  static const double alignmentTolerance = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (s <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = s / 2;
    final r = radius - s * 0.03;

    // Outer bezel and face.
    canvas.drawCircle(center, r, Paint()..color = palette.surface);
    final faceRect = Rect.fromCircle(center: center, radius: r - s * 0.02);
    canvas.drawCircle(
      center,
      r - s * 0.02,
      Paint()
        ..shader = RadialGradient(
          colors: [palette.surfaceAlt, palette.surface],
          stops: const [0.0, 1.0],
        ).createShader(faceRect),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..color = palette.border,
    );
    canvas.drawCircle(
      center,
      r - s * 0.016,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = aligned && isLive
            ? palette.success.withValues(alpha: 0.5)
            : palette.divider,
    );

    final dialHeading = isLive ? heading : 0.0;
    final tickOuter = r - s * 0.026;

    // Ticks every 5°.
    for (var degree = 0; degree < 360; degree += 5) {
      final angle = degreesToRadians(-90 + degree - dialHeading);
      final isCardinal = degree % 90 == 0;
      final isThirty = degree % 30 == 0;
      final isFifteen = degree % 15 == 0;
      final length = isCardinal
          ? s * 0.050
          : isThirty
          ? s * 0.036
          : isFifteen
          ? s * 0.026
          : s * 0.014;
      final width = isCardinal
          ? s * 0.008
          : isThirty
          ? s * 0.005
          : s * 0.0035;
      final color = isCardinal
          ? palette.textPrimary
          : isThirty
          ? palette.textSecondary
          : palette.textMuted.withValues(alpha: isFifteen ? 0.7 : 0.45);
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * (tickOuter - length),
        center + dir * tickOuter,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    // Cardinal letters stay upright while orbiting the dial.
    final labelRadius = r - s * 0.125;
    const cardinals = <(String, double)>[
      ('N', 0),
      ('E', 90),
      ('S', 180),
      ('W', 270),
    ];
    for (final (label, degree) in cardinals) {
      final angle = degreesToRadians(-90 + degree - dialHeading);
      final position = center + Offset(math.cos(angle), math.sin(angle)) * labelRadius;
      final isNorth = degree == 0;
      final painter = TextPainter(
        text: TextSpan(
          text: tr(label),
          style: TextStyle(
            fontFamily: displayFamily,
            fontSize: s * 0.056,
            fontWeight: FontWeight.w700,
            height: 1,
            color: isNorth
                ? (palette.isDark ? palette.gold : palette.accent)
                : palette.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        position - Offset(painter.width / 2, painter.height / 2),
      );
    }

    // Qibla needle.
    final qiblaAngle = degreesToRadians(
      -90 + normalizeDegrees(qiblaBearing) - dialHeading,
    );
    final direction = Offset(math.cos(qiblaAngle), math.sin(qiblaAngle));
    final perpendicular = Offset(-direction.dy, direction.dx);
    final markerCenter = center + direction * (r - s * 0.14);
    final markerRadius = s * 0.05;
    final tipDistance = (r - s * 0.14 - markerRadius - s * 0.012);
    final needleTip = center + direction * tipDistance;
    final needleBase = center + direction * (s * 0.07);
    final needleHalfWidth = s * 0.021;

    final needle = Path()
      ..moveTo(needleTip.dx, needleTip.dy)
      ..lineTo(
        needleBase.dx + perpendicular.dx * needleHalfWidth,
        needleBase.dy + perpendicular.dy * needleHalfWidth,
      )
      ..lineTo(
        needleBase.dx - perpendicular.dx * needleHalfWidth,
        needleBase.dy - perpendicular.dy * needleHalfWidth,
      )
      ..close();
    final needleColor = aligned && isLive
        ? palette.success
        : (palette.isDark ? palette.gold : palette.accent);
    canvas.drawPath(
      needle,
      Paint()
        ..shader = RadialGradient(
          colors: [
            needleColor.withValues(alpha: 0.45),
            needleColor.withValues(alpha: 0.95),
          ],
          stops: const [0.35, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: tipDistance)),
    );

    // Soft glow behind the marker when aligned.
    if (aligned && isLive) {
      canvas.drawCircle(
        markerCenter,
        markerRadius * 1.7,
        Paint()
          ..color = palette.success.withValues(alpha: palette.isDark ? 0.20 : 0.16),
      );
    }

    // Kaaba marker badge.
    canvas.drawCircle(
      markerCenter,
      markerRadius,
      Paint()..color = const Color(0xFF101012),
    );
    canvas.drawCircle(
      markerCenter,
      markerRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = needleColor,
    );
    final cube = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: markerCenter,
        width: markerRadius * 0.92,
        height: markerRadius * 1.0,
      ),
      Radius.circular(markerRadius * 0.14),
    );
    canvas.drawRRect(cube, Paint()..color = const Color(0xFF1C1C20));
    canvas.drawRRect(
      cube,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.004
        ..color = palette.goldSoft.withValues(alpha: 0.85),
    );
    // Gold band (Kiswah) near the top of the cube.
    final bandRect = Rect.fromCenter(
      center: Offset(markerCenter.dx, markerCenter.dy - markerRadius * 0.22),
      width: markerRadius * 0.92,
      height: markerRadius * 0.18,
    );
    canvas.drawRect(
      bandRect,
      Paint()..color = palette.gold.withValues(alpha: 0.95),
    );

    // Center hub.
    canvas.drawCircle(center, s * 0.04, Paint()..color = palette.surface);
    canvas.drawCircle(
      center,
      s * 0.04,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.006
        ..color = palette.border,
    );
    canvas.drawCircle(
      center,
      s * 0.013,
      Paint()..color = needleColor,
    );

    // Fixed index marker at the top of the phone (direction the phone faces).
    final topY = center.dy - r;
    final index = Path()
      ..moveTo(center.dx - s * 0.026, topY - s * 0.004)
      ..lineTo(center.dx + s * 0.026, topY - s * 0.004)
      ..lineTo(center.dx, topY + s * 0.036)
      ..close();
    canvas.drawPath(
      index,
      Paint()..color = aligned && isLive ? palette.success : palette.gold,
    );
  }

  @override
  bool shouldRepaint(covariant QiblaDialPainter oldDelegate) {
    return oldDelegate.heading != heading ||
        oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.isLive != isLive ||
        oldDelegate.aligned != aligned ||
        oldDelegate.palette != palette ||
        oldDelegate.displayFamily != displayFamily;
  }
}
