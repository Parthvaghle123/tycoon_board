import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Dusk sky, skyline and ground that a banner's artwork stands on.
class CityScenePainter extends CustomPainter {
  const CityScenePainter();

  /// Where the skyline meets the ground, as a fraction of the height.
  static const _horizon = 0.64;

  // Width and height of each building, as fractions of the scene.
  static const _buildings = [
    (0.09, 0.24),
    (0.07, 0.36),
    (0.10, 0.18),
    (0.08, 0.30),
    (0.11, 0.21),
    (0.07, 0.27),
    (0.10, 0.17),
    (0.08, 0.33),
    (0.09, 0.22),
    (0.07, 0.39),
    (0.14, 0.26),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final scene = Offset.zero & size;

    canvas.drawRect(
      scene,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3B2A9E), Color(0xFF7A4FE0), Color(0xFFF0A3D0)],
          stops: [0, 0.38, _horizon],
        ).createShader(scene),
    );

    _paintSkyline(canvas, size);
    // Keep the clouds below the title, even in a short banner.
    final cloudTop = math.max(h * 0.26, 84.0);
    _paintCloud(canvas, Offset(w * 0.12, cloudTop + h * 0.04), w * 0.15);
    _paintCloud(canvas, Offset(w * 0.88, cloudTop), w * 0.13);

    // Curved ground, with a soft shadow directly below the artwork.
    final ground = Rect.fromLTRB(-w * 0.25, h * 0.58, w * 1.25, h * 1.5);
    canvas
      ..drawOval(
        ground,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF5A38C2), Color(0xFF2A1A78)],
            stops: [0, 0.45],
          ).createShader(ground),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(w / 2, h * 0.84),
          width: w * 0.86,
          height: h * 0.28,
        ),
        Paint()
          ..color = const Color(0x80140A40)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
  }

  void _paintSkyline(Canvas canvas, Size size) {
    final base = size.height * (_horizon + 0.06);
    final wall = Paint()..color = const Color(0x8C4B2FA8);
    final window = Paint()..color = const Color(0x80FFE08A);
    final unit = size.width / 60;

    var x = 0.0;
    for (final (widthFactor, heightFactor) in _buildings) {
      final building = Rect.fromLTRB(
        x,
        base - size.height * heightFactor,
        x + size.width * widthFactor - 2,
        base,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          building,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        wall,
      );

      final columns = (building.width / (unit * 2)).floor();
      final inset = (building.width - (columns * 2 - 1) * unit) / 2;
      for (var row = 0; row < 4; row++) {
        for (var column = 0; column < columns; column++) {
          // Leave some windows dark so the pattern does not look uniform.
          if ((row * 2 + column + columns) % 3 == 0) continue;
          canvas.drawRect(
            Rect.fromLTWH(
              building.left + inset + column * unit * 2,
              building.top + unit * (1.2 + row * 2.2),
              unit,
              unit * 1.2,
            ),
            window,
          );
        }
      }
      x += size.width * widthFactor;
    }
  }

  void _paintCloud(Canvas canvas, Offset center, double width) {
    canvas.drawPath(
      Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center + Offset(0, width * 0.12),
              width: width,
              height: width * 0.24,
            ),
            Radius.circular(width * 0.12),
          ),
        )
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(-width * 0.14, 0),
            radius: width * 0.17,
          ),
        )
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(width * 0.12, -width * 0.05),
            radius: width * 0.22,
          ),
        ),
      Paint()..color = const Color(0x8CFFFFFF),
    );
  }

  @override
  bool shouldRepaint(CityScenePainter oldDelegate) => false;
}
