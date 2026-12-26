import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';
import 'scene_canvas.dart';

typedef _Face = ({
  List<Point3> points,
  Point3 normal,
  Color color,
  int layer,
  bool isBright,
});

/// A small solid model, built from simple shapes.
///
/// Its shapes lie in layers. The camera always looks down, so whatever stands
/// on top of something else belongs in a higher layer. Within a layer, the
/// parts that are further away are drawn first.
class Mesh {
  final List<_Face> _faces = [];

  /// The layer that new shapes are added to.
  int layer = 0;

  void _add(
    List<Point3> points,
    Point3 normal,
    Color color, {
    bool isBright = false,
  }) => _faces.add((
    points: points,
    normal: normal,
    color: color,
    layer: layer,
    isBright: isBright,
  ));

  /// A block with a convex [bottom] outline that may change into another [top]
  /// outline with as many corners.
  void loft(
    List<Offset> bottom,
    double z0,
    List<Offset> top,
    double z1,
    Color color, {
    Color? topColor,
  }) {
    final center = bottom.reduce((a, b) => a + b) / bottom.length.toDouble();
    for (var i = 0; i < bottom.length; i++) {
      final next = (i + 1) % bottom.length;
      final a = bottom[i];
      final b = bottom[next];
      var out = Offset(b.dy - a.dy, a.dx - b.dx);
      final middle = (a + b) / 2;
      if (_dot(out, middle - center) < 0) out = -out;
      out = out / out.distance;
      // Leans down where the block grows wider towards its top.
      final grows = _dot((top[i] + top[next]) / 2 - middle, out);
      _add(
        [
          (a.dx, a.dy, z0),
          (b.dx, b.dy, z0),
          (top[next].dx, top[next].dy, z1),
          (top[i].dx, top[i].dy, z1),
        ],
        (out.dx, out.dy, -grows / (z1 - z0)),
        color,
      );
    }
    _add(
      [for (final point in top) (point.dx, point.dy, z1)],
      (0, 0, 1),
      topColor ?? color,
    );
  }

  static double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

  void block(
    List<Offset> outline,
    double z0,
    double z1,
    Color color, {
    Color? topColor,
  }) => loft(outline, z0, outline, z1, color, topColor: topColor);

  void box(Rect rect, double z0, double z1, Color color, {Color? topColor}) =>
      block(
        [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft],
        z0,
        z1,
        color,
        topColor: topColor,
      );

  /// A thin upright plate in the x-z plane at [y], seen from both sides.
  void plate(List<Offset> outline, double y, Color color) {
    for (final side in const [-1.0, 1.0]) {
      _add(
        [for (final point in outline) (point.dx, y + side * 0.008, point.dy)],
        (0, side, 0),
        color,
        isBright: true,
      );
    }
  }

  /// A round shape. The [profile] gives its radius and its place along the
  /// axis, which has to increase. [at] turns that axis: it gets two directions
  /// across the axis, and the place along it.
  void round(
    List<Offset> profile,
    Color color, {
    Point3 Function(double u, double v, double along) at = _upright,
    int sides = 14,
    bool isBright = false,
  }) {
    final origin = at(0, 0, 0);
    Point3 direction(double u, double v, double along) {
      final to = at(u, v, along);
      return (to.$1 - origin.$1, to.$2 - origin.$2, to.$3 - origin.$3);
    }

    Point3 point(Offset p, int side) {
      final angle = side * 2 * math.pi / sides;
      return at(p.dx * math.cos(angle), p.dx * math.sin(angle), p.dy);
    }

    List<Point3> ring(Offset p) => [
      for (var side = 0; side < sides; side++) point(p, side),
    ];

    for (var i = 0; i + 1 < profile.length; i++) {
      final a = profile[i];
      final b = profile[i + 1];
      for (var side = 0; side < sides; side++) {
        final angle = (side + 0.5) * 2 * math.pi / sides;
        final out = b.dy - a.dy;
        _add(
          [
            point(a, side),
            point(a, side + 1),
            point(b, side + 1),
            point(b, side),
          ],
          direction(out * math.cos(angle), out * math.sin(angle), a.dx - b.dx),
          color,
          isBright: isBright,
        );
      }
    }
    if (profile.first.dx > 0) {
      _add(ring(profile.first), direction(0, 0, -1), color, isBright: isBright);
    }
    if (profile.last.dx > 0) {
      _add(ring(profile.last), direction(0, 0, 1), color, isBright: isBright);
    }
  }

  static Point3 _upright(double u, double v, double along) => (u, v, along);

  /// A flat rectangle painted on one of the four sides of a block. [side]
  /// counts quarter turns from the front, and [out] is the distance of that
  /// side from the centre.
  void panel(
    int side,
    double out,
    double left,
    double right,
    double z0,
    double z1,
    Color color,
  ) {
    Point3 at(double out, double along, double z) => switch (side) {
      0 => (along, out, z),
      1 => (out, -along, z),
      2 => (-along, -out, z),
      _ => (-out, along, z),
    };
    _add(
      [
        at(out, left, z0),
        at(out, right, z0),
        at(out, right, z1),
        at(out, left, z1),
      ],
      at(1, 0, 0),
      color,
    );
  }

  /// Turns everything added so far around the upright axis.
  void turn(double angle) {
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    Point3 turned(Point3 p) =>
        (p.$1 * cos - p.$2 * sin, p.$1 * sin + p.$2 * cos, p.$3);
    for (var i = 0; i < _faces.length; i++) {
      final face = _faces[i];
      _faces[i] = (
        points: face.points.map(turned).toList(),
        normal: turned(face.normal),
        color: face.color,
        layer: face.layer,
        isBright: face.isBright,
      );
    }
  }

  /// Draws the model with its origin at [foot]. One unit of it is [scale] on
  /// the board.
  void paint(SceneCanvas scene, Point3 foot, double scale) {
    final camera = scene.camera;
    final visible = <({_Face face, List<Point3> points, double distance})>[];
    for (final face in _faces) {
      final points = [
        for (final (x, y, z) in face.points)
          (foot.$1 + x * scale, foot.$2 + y * scale, foot.$3 + z * scale),
      ];
      if (!camera.sees(points.first, face.normal)) continue;
      var distance = 0.0;
      for (final point in points) {
        distance += camera.distanceTo(point);
      }
      visible.add((
        face: face,
        points: points,
        distance: distance / points.length,
      ));
    }
    visible.sort((a, b) {
      final byLayer = a.face.layer.compareTo(b.face.layer);
      return byLayer != 0 ? byLayer : b.distance.compareTo(a.distance);
    });

    for (final (:face, :points, distance: _) in visible) {
      final light = camera.brightness(face.normal);
      scene.polygon(
        points,
        // Things that shine have no dark side.
        SceneCanvas.shade(face.color, face.isBright ? 0.6 + light / 2 : light),
      );
    }
  }
}
