import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';

/// Draws solid shapes as the [camera] sees them. Later shapes cover earlier
/// ones, so they have to be drawn from back to front.
class SceneCanvas {
  const SceneCanvas(this.canvas, this.camera);

  final Canvas canvas;
  final BoardCamera camera;

  /// A flat face, lit by the direction of its [normal]. Nothing is drawn when
  /// it points away.
  void face(List<Point3> points, Point3 normal, Color color) {
    if (!camera.sees(points.first, normal)) return;
    polygon(points, shade(color, camera.brightness(normal)));
  }

  /// A face with exactly this [color].
  void polygon(List<Point3> points, Color color) {
    final path = Path()..addPolygon(points.map(camera.project).toList(), true);
    canvas
      ..drawPath(path, Paint()..color = color)
      // Hides the hairline gaps between neighbouring faces.
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..strokeJoin = StrokeJoin.round,
      );
  }

  /// A block standing on the convex [outline], from [bottom] to [top].
  void block(
    List<Offset> outline,
    double bottom,
    double top,
    Color color, {
    Color? topColor,
    bool hasTop = true,
  }) {
    final center = outline.reduce((a, b) => a + b) / outline.length.toDouble();
    for (var i = 0; i < outline.length; i++) {
      final a = outline[i];
      final b = outline[(i + 1) % outline.length];
      final edge = b - a;
      var normal = Offset(edge.dy, -edge.dx);
      final outwards = (a + b) / 2 - center;
      if (normal.dx * outwards.dx + normal.dy * outwards.dy < 0) {
        normal = -normal;
      }
      face(
        [
          (a.dx, a.dy, bottom),
          (b.dx, b.dy, bottom),
          (b.dx, b.dy, top),
          (a.dx, a.dy, top),
        ],
        (normal.dx, normal.dy, 0),
        color,
      );
    }
    if (hasTop) {
      polygon([
        for (final point in outline) (point.dx, point.dy, top),
      ], topColor ?? color);
    }
  }

  static Color shade(Color color, double brightness) => brightness < 1
      ? Color.lerp(Colors.black, color, brightness)!
      : Color.lerp(color, Colors.white, brightness - 1)!;
}

/// Corner points of a square with rounded corners.
List<Offset> roundedSquare(Offset center, double width, double radius) {
  const steps = 5;
  final inner = width / 2 - radius;
  return [
    for (var corner = 0; corner < 4; corner++)
      for (var step = 0; step <= steps; step++)
        center +
            Offset(
              corner == 0 || corner == 3 ? inner : -inner,
              corner < 2 ? inner : -inner,
            ) +
            Offset.fromDirection(
              (corner + step / steps) * 3.14159265 / 2,
              radius,
            ),
  ];
}
