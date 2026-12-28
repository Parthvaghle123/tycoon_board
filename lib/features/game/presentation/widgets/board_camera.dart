import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A point or direction in the space of the board: x to the right and y
/// towards the viewer, both from the centre of the board, and z up. The board
/// is 1 wide.
typedef Point3 = (double x, double y, double z);

/// Looks at the board in perspective, from any side. At a [zoom] of 1 it shows
/// the board as large as fits in the view.
class BoardCamera {
  BoardCamera({
    required this.yaw,
    required this.tilt,
    required Size view,
    this.zoom = 1,
    Offset pan = Offset.zero,
  }) : _cosYaw = math.cos(yaw),
       _sinYaw = math.sin(yaw),
       _cosTilt = math.cos(tilt),
       _sinTilt = math.sin(tilt),
       _distance = _eyeDistance {
    var bounds = Rect.fromPoints(_projectRaw(_extent.first), Offset.zero);
    for (final point in _extent) {
      final at = _projectRaw(point);
      bounds = bounds.expandToInclude(Rect.fromPoints(at, at));
    }
    _scale =
        math.min(view.width / bounds.width, view.height / bounds.height) * zoom;

    // Only as far as the edges of the board, and a little further.
    double limit(double board, double view) =>
        math.max((board * _scale - view) / 2, 0) +
        view * 0.1 * (zoom - 1).clamp(0, 1);
    final across = limit(bounds.width, view.width);
    final down = limit(bounds.height, view.height);
    this.pan = Offset(pan.dx.clamp(-across, across), pan.dy.clamp(-down, down));
    _origin = view.center(this.pan) - bounds.center * _scale;
  }

  /// The view of [outer] on a model in the middle of the board, one unit of
  /// which is [size] on the board.
  BoardCamera.onModel(BoardCamera outer, double size)
    : yaw = outer.yaw,
      tilt = outer.tilt,
      zoom = outer.zoom,
      _cosYaw = outer._cosYaw,
      _sinYaw = outer._sinYaw,
      _cosTilt = outer._cosTilt,
      _sinTilt = outer._sinTilt,
      _distance = outer._distance / size {
    pan = outer.pan;
    _scale = outer._scale * size;
    _origin = outer._origin;
  }

  static const minTilt = 0.12;
  static const maxTilt = 1.0;
  static const minZoom = 0.7;
  static const maxZoom = 3.0;

  /// From the eye to the centre of the board.
  static const _eyeDistance = 2.6;

  /// What has to stay in view: the board, and the pawns on its corners.
  static final List<Point3> _extent = [
    for (final x in [-0.5, 0.5])
      for (final y in [-0.5, 0.5])
        for (final z in [-0.07, 0.06]) (x, y, z),
  ];

  /// How far the board is turned, in radians.
  final double yaw;

  /// 0 looks straight down on the board.
  final double tilt;

  final double zoom;

  /// How far the board is moved, in pixels, kept within reach of the view.
  late final Offset pan;

  final double _cosYaw;
  final double _sinYaw;
  final double _cosTilt;
  final double _sinTilt;

  /// [_eyeDistance] in the units of this camera.
  final double _distance;
  late final double _scale;
  late final Offset _origin;

  /// How near a point is to the viewer, seen along the ground.
  double nearness(Point3 point) => point.$1 * _sinYaw + point.$2 * _cosYaw;

  /// Grows with the distance from the viewer.
  double distanceTo(Point3 point) => _perspective(point);

  double _perspective(Point3 point) =>
      1 - (nearness(point) * _sinTilt + point.$3 * _cosTilt) / _distance;

  Offset _projectRaw(Point3 point) =>
      Offset(
        point.$1 * _cosYaw - point.$2 * _sinYaw,
        nearness(point) * _cosTilt - point.$3 * _sinTilt,
      ) /
      _perspective(point);

  Offset project(Point3 point) => _origin + _projectRaw(point) * _scale;

  /// Pixels that one unit takes up at [point].
  double scaleAt(Point3 point) => _scale / _perspective(point);

  /// Where the viewer is.
  late final Point3 eye = (
    _distance * _sinTilt * _sinYaw,
    _distance * _sinTilt * _cosYaw,
    _distance * _cosTilt,
  );

  /// Whether the outside of a face through [point] can be seen.
  bool sees(Point3 point, Point3 normal) =>
      normal.$1 * (eye.$1 - point.$1) +
          normal.$2 * (eye.$2 - point.$2) +
          normal.$3 * (eye.$3 - point.$3) >
      0;

  /// How bright a face is, around 1. The light stays at the viewer's upper
  /// left while the board turns.
  double brightness(Point3 normal) {
    final (x, y, z) = normal;
    final length = math.sqrt(x * x + y * y + z * z);
    final right = x * _cosYaw - y * _sinYaw;
    final light = (-0.5 * right + 0.45 * nearness(normal) + 0.74 * z) / length;
    return 0.56 + 0.56 * math.max(light, 0);
  }

  /// Lays a square widget, [width] pixels wide, on the board at height [z].
  Matrix4 surface(double width, double z) =>
      // The widget starts at its top left corner, the board at its centre.
      plane((-0.5, -0.5, z), (1 / width, 0, 0), (0, 1 / width, 0));

  /// Lays a drawing on a flat surface. Its origin is at [origin], and [right]
  /// and [down] are where one pixel of it leads.
  Matrix4 plane(Point3 origin, Point3 right, Point3 down) {
    // Where a point or a step leads, before the division by the perspective,
    // which only a point starts at 1.
    List<double> column(Point3 of, double one) {
      final near = nearness(of);
      final w = one - (near * _sinTilt + of.$3 * _cosTilt) / _distance;
      return [
        (of.$1 * _cosYaw - of.$2 * _sinYaw) * _scale + w * _origin.dx,
        (near * _cosTilt - of.$3 * _sinTilt) * _scale + w * _origin.dy,
        0,
        w,
      ];
    }

    return Matrix4.fromList([
      ...column(right, 0),
      ...column(down, 0),
      ...[0, 0, 1, 0],
      ...column(origin, 1),
    ]);
  }
}
