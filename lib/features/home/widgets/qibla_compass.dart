import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/qibla_utils.dart';
import '../../../widgets/icons/app_icons.dart';

class QiblaCompass extends StatefulWidget {
  final double lat;
  final double lon;

  const QiblaCompass({super.key, required this.lat, required this.lon});

  @override
  State<QiblaCompass> createState() => _QiblaCompassState();
}

class _QiblaCompassState extends State<QiblaCompass> {
  double? _heading;
  bool _active = false;
  String? _status;
  StreamSubscription? _compassSub;

  double get bearing => qiblaBearing(widget.lat, widget.lon);
  int get distance => haversineKm(
        widget.lat,
        widget.lon,
        kaaba.lat,
        kaaba.lon,
      );

  String get _cardinal {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[(bearing / 45).round() % 8];
  }

  bool get _facingQibla {
    if (!_active || _heading == null) return false;
    final diff = (bearing - _heading! + 540) % 360 - 180;
    return diff.abs() < 10;
  }

  String get _turnHint {
    if (!_active || _heading == null) return '';
    final diff = (bearing - _heading! + 540) % 360 - 180;
    final abs = diff.abs();
    final dir = diff > 0 ? 'left' : 'right';
    if (abs < 10) return 'Facing Qibla!';
    return 'Rotate $abs° $dir';
  }

  void _toggleCompass() async {
    if (_active) {
      _compassSub?.cancel();
      _compassSub = null;
      setState(() {
        _active = false;
        _heading = null;
        _status = null;
      });
      return;
    }

    try {
      _compassSub = FlutterCompass.events!.listen((event) {
        if (!mounted) return;
        if (event.heading != null) {
          setState(() => _heading = event.heading);
        }
      });
      setState(() {
        _active = true;
        _status = 'Hold your device flat \u2014 the Kaaba marks Qibla.';
      });
    } catch (e) {
      setState(() => _status = 'Unable to read the compass.');
    }
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dialRotation = _active && _heading != null ? -_heading! : 0.0;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.white10),
        borderRadius: BorderRadius.circular(24),
        color: AppColors.whiteOpacity4,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Row(
                  children: [
                    AppIcons.compass(size: 20),
                    const SizedBox(width: 10),
                    const Text(
                      AppStrings.qiblaDirection,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.white5,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppColors.white10),
                      ),
                      child: Text(
                        '${distance.toString()} ${AppStrings.kmToMakkah}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.cream60,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: SizedBox(
                        height: 216,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 216,
                              height: 216,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.white10),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.white.withValues(alpha: 0.06),
                                    Colors.transparent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 40,
                                    offset: const Offset(0, 0),
                                    spreadRadius: -20,
                                  ),
                                ],
                              ),
                            ),
                            Transform.rotate(
                              angle: dialRotation * pi / 180,
                              child: SizedBox(
                                width: 180,
                                height: 180,
                                child: CustomPaint(
                                  painter: _CompassDialPainter(),
                                ),
                              ),
                            ),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.nightOpacity85,
                                border: Border.all(color: AppColors.gold25),
                              ),
                              child: Center(
                                child: AppIcons.kaaba(size: 24),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _QiblaNeedlePainter(bearing),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _active && _heading != null
                                  ? (_facingQibla
                                      ? AppColors.qiblaCorrect
                                      : AppColors.qiblaWrong)
                                  : AppColors.gold25,
                              border: Border.all(
                                color: _active && _heading != null
                                    ? (_facingQibla
                                        ? AppColors.qiblaCorrect
                                        : AppColors.qiblaWrong)
                                    : AppColors.gold25,
                              ),
                              boxShadow: _active && _heading != null && _facingQibla
                                  ? [
                                      BoxShadow(
                                        color: AppColors.qiblaCorrect
                                            .withValues(alpha: 0.4),
                                        blurRadius: 20,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: AppIcons.kaaba(size: 32),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _active && _heading != null
                                ? (_facingQibla ? 'Qibla found' : _turnHint)
                                : '$_cardinal \u00B7 ${AppStrings.fromNorth}',
                            style: TextStyle(
                              fontSize: _active && _heading != null
                                  ? (_facingQibla ? 14 : 13)
                                  : 13,
                              fontWeight: _active &&
                                      _heading != null &&
                                      _facingQibla
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: _active && _heading != null
                                  ? (_facingQibla
                                      ? AppColors.qiblaCorrect
                                      : AppColors.cream70)
                                  : AppColors.cream55,
                            ),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: _toggleCompass,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.gold25),
                                borderRadius: BorderRadius.circular(99),
                                color: AppColors.gold25,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcons.locate(size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      _active
                                          ? AppStrings.compassOn
                                          : AppStrings.useLiveCompass,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_status != null) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              width: 200,
                              child: Text(
                                _status!,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.cream50,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..color = const Color(0xFFE9C97F)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int deg = 0; deg < 360; deg += 10) {
      final rad = deg * pi / 180;
      final isCardinal = deg % 90 == 0;
      final isMid = deg % 30 == 0;
      final tickLength = isCardinal ? 12.0 : (isMid ? 8.0 : 6.0);
      final tickWidth = isCardinal ? 2.0 : 1.0;
      final innerR = radius - tickLength;

      paint.strokeWidth = tickWidth;
      paint.color = isCardinal
          ? AppColors.gold70
          : isMid
              ? AppColors.cream40
              : AppColors.cream20;

      final outer = Offset(
        center.dx + radius * sin(rad),
        center.dy - radius * cos(rad),
      );
      final inner = Offset(
        center.dx + innerR * sin(rad),
        center.dy - innerR * cos(rad),
      );
      canvas.drawLine(inner, outer, paint);

      if (isCardinal) {
        final labelR = radius - 20;
        final labelPos = Offset(
          center.dx + labelR * sin(rad),
          center.dy - labelR * cos(rad),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: ['N', 'E', 'S', 'W'][deg ~/ 90],
            style: TextStyle(
              color: deg == 0 ? AppColors.gold : AppColors.cream55,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          labelPos - Offset(tp.width / 2, tp.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _QiblaNeedlePainter extends CustomPainter {
  final double bearing;

  _QiblaNeedlePainter(this.bearing);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final needleLength = radius * 0.85;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(bearing * pi / 180);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    paint.color = AppColors.gold.withValues(alpha: 0.2);
    paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawLine(
      Offset(0, 0),
      Offset(0, -needleLength),
      paint,
    );

    paint.color = AppColors.gold.withValues(alpha: 0.85);
    paint.maskFilter = null;
    canvas.drawLine(
      Offset(0, 0),
      Offset(0, -needleLength),
      paint,
    );

    paint.color = AppColors.gold;
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(Offset(0, -needleLength), 5, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QiblaNeedlePainter oldDelegate) =>
      oldDelegate.bearing != bearing;
}
