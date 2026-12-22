import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The Salat mark: a gold crescent and star on a deep emerald roundel.
class SalatMark extends StatelessWidget {
  const SalatMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF12645A), Color(0xFF063330), Color(0xFF04161C)],
          ),
          border: Border.all(
            color: AppColors.gold.withValues(alpha: 0.38),
            width: size * 0.018,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: size * 0.22,
              offset: Offset(0, size * 0.08),
            ),
          ],
        ),
        child: CustomPaint(painter: _SalatMarkPainter()),
      ),
    );
  }
}

class _SalatMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(s * 0.5, s * 0.5);

    final outer = Rect.fromCircle(center: center, radius: s * 0.27);
    final inner = Rect.fromCircle(
      center: Offset(center.dx + s * 0.092, center.dy - s * 0.035),
      radius: s * 0.225,
    );
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(outer),
      Path()..addOval(inner),
    );
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF6E3B4), Color(0xFFE9C97F), Color(0xFFC79A45)],
      ).createShader(Rect.fromCircle(center: center, radius: s * 0.32));
    canvas.drawPath(crescent, goldPaint);

    // Four-pointed star beside the crescent opening.
    final starCenter = Offset(s * 0.645, s * 0.345);
    final starRadius = s * 0.085;
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final radius = i.isEven ? starRadius : starRadius * 0.36;
      final point = Offset(
        starCenter.dx + math.cos(angle) * radius,
        starCenter.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFF3E2B6));

    // Small dot accent.
    canvas.drawCircle(
      Offset(s * 0.7, s * 0.66),
      s * 0.022,
      Paint()..color = const Color(0xFFE9C97F).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
