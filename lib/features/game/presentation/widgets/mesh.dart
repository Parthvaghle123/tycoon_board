import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';
import 'scene_canvas.dart';

/// A flat side of a model. A class rather than a record, since sorting records
/// is many times slower.
class _Face {
  _Face(
    this.points,
    this.normal,
    this.color, {
    required this.layer,
    required this.isBright,
  }) : center = _middle(points);

  final List<Point3> points;
  final Point3 center;
  final Point3 normal;
  final Color color;
  final int layer;
  final bool isBright;

  /// From the viewer, in the frame that is being drawn.
  double distance = 0;

  static Point3 _middle(List<Point3> points) {
    var (x, y, z) = (0.0, 0.0, 0.0);
    for (final point in points) {
      x += point.$1;
      y += point.$2;
      z += point.$3;
    }
    return (x / points.length, y / points.length, z / points.length);
  }
}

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
  }) => _faces.add(
    _Face(points, normal, color, layer: layer, isBright: isBright),
  );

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
      _faces[i] = _Face(
        face.points.map(turned).toList(),
        turned(face.normal),
        face.color,
        layer: face.layer,
        isBright: face.isBright,
      );
    }
  }

  /// Draws the model with its origin at [foot]. One unit of it is [scale] on
  /// the board.
  ///
  /// All faces go to the canvas in one call, since this runs for every frame
  /// while the board turns.
  void paint(SceneCanvas scene, Point3 foot, double scale) {
    final camera = scene.camera;
    // Where the viewer is, as seen from the model.
    final eye = (
      (camera.eye.$1 - foot.$1) / scale,
      (camera.eye.$2 - foot.$2) / scale,
      (camera.eye.$3 - foot.$3) / scale,
    );

    final visible = <_Face>[];
    var corners = 0;
    for (final face in _faces) {
      final (nx, ny, nz) = face.normal;
      final (px, py, pz) = face.points.first;
      if (nx * (eye.$1 - px) + ny * (eye.$2 - py) + nz * (eye.$3 - pz) <= 0) {
        continue;
      }
      final (x, y, z) = face.center;
      face.distance = camera.distanceTo((
        foot.$1 + x * scale,
        foot.$2 + y * scale,
        foot.$3 + z * scale,
      ));
      visible.add(face);
      corners += (face.points.length - 2) * 3;
    }
    visible.sort((a, b) {
      final byLayer = a.layer.compareTo(b.layer);
      return byLayer != 0 ? byLayer : b.distance.compareTo(a.distance);
    });

    final positions = Float32List(corners * 2);
    final colors = Int32List(corners);
    var corner = 0;
    for (final face in visible) {
      final light = camera.brightness(face.normal);
      final color = SceneCanvas.shade(
        face.color,
        // Things that shine have no dark side.
        face.isBright ? 0.6 + light / 2 : light,
      ).toARGB32();
      void add(Offset at) {
        positions[corner * 2] = at.dx;
        positions[corner * 2 + 1] = at.dy;
        colors[corner++] = color;
      }

      Offset project(Point3 point) => camera.project((
        foot.$1 + point.$1 * scale,
        foot.$2 + point.$2 * scale,
        foot.$3 + point.$3 * scale,
      ));
      final first = project(face.points.first);
      var previous = project(face.points[1]);
      for (var i = 2; i < face.points.length; i++) {
        final next = project(face.points[i]);
        add(first);
        add(previous);
        add(next);
        previous = next;
      }
    }

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      positions,
      colors: colors,
    );
    scene.canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }
}
