import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AppIcons {
  static Widget logo({double size = 24, Color? color}) => Icon(
        Icons.nightlight_round,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget pin({double size = 24, Color? color}) => Icon(
        Icons.location_on,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget search({double size = 24, Color? color}) => Icon(
        Icons.search,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget locate({double size = 24, Color? color}) => Icon(
        Icons.my_location,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget gear({double size = 24, Color? color}) => Icon(
        Icons.settings,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget clock(double size, {Color? color}) => Icon(
        Icons.access_time,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget calendar({double size = 24, Color? color}) => Icon(
        Icons.calendar_month,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget compass({double size = 24, Color? color}) => Icon(
        Icons.compass_calibration,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget chevronDown({double size = 24, Color? color}) => Icon(
        Icons.keyboard_arrow_down,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget close({double size = 24, Color? color}) => Icon(
        Icons.close,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget check({double size = 24, Color? color}) => Icon(
        Icons.check,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget sparkle({double size = 24, Color? color}) => Icon(
        Icons.auto_awesome,
        size: size,
        color: color ?? AppColors.gold,
      );

  static Widget kaaba({double size = 24, Color? color}) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _KaabaPainter(color ?? AppColors.gold),
        ),
      );
}

class _KaabaPainter extends CustomPainter {
  final Color color;

  _KaabaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final s = size.width / 24;
    canvas.scale(s, s);

    // Main body (rectangle)
    canvas.drawRect(const Rect.fromLTWH(4, 7, 16, 10), paint);

    // Horizontal line (waist)
    canvas.drawLine(const Offset(4, 11), const Offset(20, 11), paint);

    // Top triangle (roof)
    final roof = Path()
      ..moveTo(7, 7)
      ..lineTo(12, 4)
      ..lineTo(17, 7);
    canvas.drawPath(roof, paint);

    // Door
    canvas.drawLine(const Offset(9, 14), const Offset(9, 17), paint);
    canvas.drawLine(const Offset(15, 14), const Offset(15, 17), paint);
  }

  @override
  bool shouldRepaint(covariant _KaabaPainter oldDelegate) =>
      oldDelegate.color != color;
}
