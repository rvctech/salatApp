import 'dart:math';
import 'package:flutter/material.dart';

class IslamicBackground extends StatefulWidget {
  const IslamicBackground({super.key});

  @override
  State<IslamicBackground> createState() => _IslamicBackgroundState();
}

class _IslamicBackgroundState extends State<IslamicBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stars = _StarData.generate(34);

    return Stack(
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              children: [
                Positioned(
                  right: -128,
                  top: -160,
                  child: Container(
                    width: 576,
                    height: 576,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0x8C1D8A82),
                          Colors.transparent,
                        ],
                        stops: [0, 0.62],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -160,
                  top: MediaQuery.of(context).size.height * 0.33,
                  child: Container(
                    width: 480,
                    height: 480,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0x29E9C97F),
                          Colors.transparent,
                        ],
                        stops: [0, 0.6],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0.05,
            child: CustomPaint(
              painter: _KhatimPainter(),
            ),
          ),
        ),
        ...stars.map((s) => Positioned(
              top: s.top,
              left: s.left,
              child: _Star(
                size: s.size,
                baseOpacity: s.opacity,
                phase: s.phase,
                speed: s.speed,
                controller: _controller,
              ),
            )),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 256,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0xE604161C),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StarData {
  final double top;
  final double left;
  final double size;
  final double opacity;
  final double phase;
  final double speed;

  const _StarData({
    required this.top,
    required this.left,
    required this.size,
    required this.opacity,
    required this.phase,
    required this.speed,
  });

  static List<_StarData> generate(int count) {
    return List.generate(count, (i) {
      final seed = (i + 1) * 1000;
      final r1 = ((sin(seed * 0.0129898) * 10000) % 1).abs();
      final r2 = ((sin(seed * 0.078233) * 10000) % 1).abs();
      final r3 = ((sin(seed * 0.04385) * 10000) % 1).abs();
      final r4 = ((sin(seed * 0.09121) * 10000) % 1).abs();
      final r5 = ((sin(seed * 0.00411) * 10000) % 1).abs();
      final r6 = ((sin(seed * 0.0077) * 10000) % 1).abs();

      return _StarData(
        top: (r1 * 100).roundToDouble(),
        left: (r2 * 100).roundToDouble(),
        size: 1.0 + (r3 * 2).roundToDouble(),
        opacity: 0.25 + r6 * 0.6,
        phase: r4 * 2 * pi,
        speed: 2.4 + r5 * 3.6,
      );
    });
  }
}

class _KhatimPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE9C97F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const patternSize = 72.0;
    final cols = (size.width / patternSize).ceil();
    final rows = (size.height / patternSize).ceil();

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final ox = c * patternSize;
        final oy = r * patternSize;
        final cx = ox + patternSize / 2;
        final cy = oy + patternSize / 2;

        canvas.drawRect(Rect.fromLTWH(ox + 18, oy + 18, 36, 36), paint);

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(45 * pi / 180);
        canvas.drawRect(Rect.fromLTWH(-18, -18, 36, 36), paint);
        canvas.restore();

        canvas.drawCircle(Offset(cx, cy), 7, paint);
        canvas.drawLine(Offset(cx, oy), Offset(cx, oy + 18), paint);
        canvas.drawLine(Offset(cx, cy + 18), Offset(cx, oy + 72), paint);
        canvas.drawLine(Offset(ox, cy), Offset(ox + 18, cy), paint);
        canvas.drawLine(Offset(cx + 18, cy), Offset(ox + 72, cy), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Star extends StatelessWidget {
  final double size;
  final double baseOpacity;
  final double phase;
  final double speed;
  final AnimationController controller;

  const _Star({
    required this.size,
    required this.baseOpacity,
    required this.phase,
    required this.speed,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final elapsed = controller.value * 12.0;
        final angle = elapsed * 2 * pi / speed + phase;
        final factor = 0.5 + 0.5 * sin(angle);
        final opacity = baseOpacity * (0.15 + 0.85 * factor);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFF4EDDD).withValues(alpha: opacity),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
