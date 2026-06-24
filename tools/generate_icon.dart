import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  const s = 1024;
  final image = img.Image(width: s, height: s);
  for (int y = 0; y < s; y++) {
    for (int x = 0; x < s; x++) {
      image.setPixelRgba(x, y, 0, 0, 0, 0);
    }
  }

  double cx(double n) => (n + 0.5) * s;
  double cy(double n) => (n + 0.5) * s;

  void fillRect(double x, double y, double w, double h) {
    final x0 = (cx(x) - w / 2 * s).round();
    final y0 = (cy(y) - h / 2 * s).round();
    final x1 = (cx(x) + w / 2 * s).round();
    final y1 = (cy(y) + h / 2 * s).round();
    for (int py = y0; py <= y1; py++) {
      if (py < 0 || py >= s) continue;
      for (int px = x0; px <= x1; px++) {
        if (px >= 0 && px < s) image.setPixelRgba(px, py, 255, 255, 255, 255);
      }
    }
  }

  void fillEllipse(double x, double y, double rx, double ry) {
    final cxi = cx(x).round();
    final cyi = cy(y).round();
    final rxi = (rx / 2 * s).round();
    final ryi = (ry / 2 * s).round();
    for (int py = -ryi; py <= 0; py++) {
      for (int px = -rxi; px <= rxi; px++) {
        if (px * px * ryi * ryi + py * py * rxi * rxi <= rxi * rxi * ryi * ryi) {
          final fx = cxi + px;
          final fy = cyi + py;
          if (fx >= 0 && fx < s && fy >= 0 && fy < s) {
            image.setPixelRgba(fx, fy, 255, 255, 255, 255);
          }
        }
      }
    }
  }

  void fillCrescent(double x, double y, double rOuter, double rInner, double shift) {
    final cxi = cx(x).round();
    final cyi = cy(y).round();
    final ro = (rOuter / 2 * s).round();
    final ri = (rInner / 2 * s).round();
    final sh = (shift / 2 * s).round();
    for (int py = -ro; py <= ro; py++) {
      for (int px = -ro; px <= ro; px++) {
        final dO = px * px + py * py;
        final dI = (px - sh) * (px - sh) + py * py;
        if (dO <= ro * ro && dI >= ri * ri) {
          final fx = cxi + px;
          final fy = cyi + py;
          if (fx >= 0 && fx < s && fy >= 0 && fy < s) {
            image.setPixelRgba(fx, fy, 255, 255, 255, 255);
          }
        }
      }
    }
  }

  void fillTriangleTip(double cxVal, double cyVal, double baseY, double tipY, double halfW) {
    final cxi = cx(cxVal).round();
    final by = cy(baseY).round();
    final ty = cy(tipY).round();
    final hw = (halfW * s).round();
    for (int py = ty; py <= by; py++) {
      final t = (py - ty) / (by - ty);
      final w = (hw * t).round();
      for (int px = -w; px <= w; px++) {
        final fx = cxi + px;
        if (fx >= 0 && fx < s && py >= 0 && py < s) {
          image.setPixelRgba(fx, py, 255, 255, 255, 255);
        }
      }
    }
  }

  // ---- Mosque shape ----
  // Base
  fillRect(0, 0.30, 0.60, 0.22);

  // Main dome (half ellipse, pointed taller)
  fillEllipse(0, 0.10, 0.26, 0.24);

  // Left minaret body
  fillRect(-0.38, 0.02, 0.07, 0.40);
  // Left minaret tip
  fillTriangleTip(-0.38, -0.18, -0.18, -0.28, 0.035);
  // Left minaret spire
  fillRect(-0.38, -0.30, 0.02, 0.03);

  // Right minaret body
  fillRect(0.38, 0.02, 0.07, 0.40);
  // Right minaret tip
  fillTriangleTip(0.38, -0.18, -0.18, -0.28, 0.035);
  // Right minaret spire
  fillRect(0.38, -0.30, 0.02, 0.03);

  // Crescent
  fillCrescent(0, -0.26, 0.050, 0.030, 0.025);

  // Spire above dome
  fillRect(0, -0.14, 0.025, 0.06);

  final png = img.encodePng(image);
  File('../assets/icon_foreground.png').writeAsBytesSync(png);
  File('../assets/icon.png').writeAsBytesSync(png);
  print('Icon generated: ${png.length} bytes');
}

