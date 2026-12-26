import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';
import 'scene_canvas.dart';

/// The domed bank in the middle of the board. All four sides are the same: a
/// wall with windows, and an entrance with columns under a gabled roof.
class BankModel {
  const BankModel(this._scene);

  static const _cream = Color(0xFFF1E3C2);
  static const _roof = Color(0xFFFFF8E6);
  static const _slate = Color(0xFF454A66);
  static const _teal = Color(0xFF2E9C9A);

  /// Size of one unit of the model on the board, and its height.
  static const _unit = 0.051;
  static const _rise = 0.03;

  static const _wall = 2.9;
  static const _front = 4.8;
  static const _eaves = 3.4;

  final SceneCanvas _scene;

  void paint() {
    _box(5.5, 0, 0.5, _slate, top: const Color(0xFF3C4058));
    for (final (x, y) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)]) {
      _scene.block(
        [
          for (final corner in roundedSquare(
            Offset(x * 4.15, y * 4.15),
            1.9,
            0.3,
          ))
            corner * _unit,
        ],
        0.5 * _rise,
        0.65 * _rise,
        const Color(0xFF7DB43A),
        topColor: const Color(0xFF93C94B),
      );
    }

    // Entrances at the back, the walls, then the entrances in front of them.
    final front = <int>[];
    for (var side = 0; side < 4; side++) {
      if (_isVisible(side)) {
        front.add(side);
      } else {
        _entrance(side);
      }
    }
    _box(_wall, 0.5, 5, _cream);
    for (final side in front) {
      _windows(side);
    }
    for (final side in front) {
      _entrance(side);
    }

    _box(_wall + 0.4, 5, 5.6, _cream, top: _roof);
    // The flat roof lies inside a bright rim.
    _scene.polygon([
      for (final point in roundedSquare(
        Offset.zero,
        (_wall + 0.05) * 2 * _unit,
        0.01,
      ))
        (point.dx, point.dy, 5.6 * _rise),
    ], const Color(0xFFDCC99C));
    _dome();
  }

  /// A point of one of the four sides: how far [out] from the centre, how far
  /// [along] the wall, and how high.
  Point3 _at(int side, double out, double along, double z) {
    final (x, y) = switch (side) {
      0 => (along, out),
      1 => (out, -along),
      2 => (-along, -out),
      _ => (-out, along),
    };
    return (x * _unit, y * _unit, z * _rise);
  }

  Point3 _normal(int side) => _at(side, 1, 0, 0);

  bool _isVisible(int side) =>
      _scene.camera.sees(_at(side, _wall, 0, 0), _normal(side));

  void _box(double half, double z0, double z1, Color color, {Color? top}) =>
      _scene.block(
        [
          for (final (x, y) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)])
            Offset(x * half * _unit, y * half * _unit),
        ],
        z0 * _rise,
        z1 * _rise,
        color,
        topColor: top,
      );

  /// A rectangle on the wall.
  void _panel(
    int side,
    double left,
    double right,
    double z0,
    double z1,
    Color color,
  ) => _scene.face(
    [
      _at(side, _wall, left, z0),
      _at(side, _wall, right, z0),
      _at(side, _wall, right, z1),
      _at(side, _wall, left, z1),
    ],
    _normal(side),
    color,
  );

  void _windows(int side) {
    for (final (at, z) in const [
      (-2.2, 1.3),
      (2.2, 1.3),
      (-2.2, 3.4),
      (2.2, 3.4),
    ]) {
      _panel(side, at - 0.45, at + 0.45, z - 0.12, z + 1.27, Colors.white);
      _panel(side, at - 0.32, at + 0.32, z, z + 1.15, _teal);
    }
  }

  void _entrance(int side) {
    void slab(double z0, double z1, double grow) => _scene.block(
      [
        for (final (out, along) in [
          (_wall, -1.6 - grow),
          (_front + grow, -1.6 - grow),
          (_front + grow, 1.6 + grow),
          (_wall, 1.6 + grow),
        ])
          switch (_at(side, out, along, 0)) {
            (final x, final y, _) => Offset(x, y),
          },
      ],
      z0 * _rise,
      z1 * _rise,
      _cream,
      topColor: const Color(0xFFFBF3DF),
    );

    slab(0.5, 0.8, 0.3);
    // The doorway, in the shade behind the columns.
    _panel(side, -0.6, 0.6, 0.8, 2.8, const Color(0xFF7A6644));

    final columns = [
      for (final along in const [-1.4, -0.47, 0.47, 1.4]) along,
    ];
    double nearness(double along) =>
        _scene.camera.nearness(_at(side, _front, along, 0));
    columns.sort((a, b) => nearness(a).compareTo(nearness(b)));
    for (final along in columns) {
      _column(_at(side, _front - 0.25, along, 0.8), 3 * _rise);
    }

    slab(3, _eaves, 0.2);
    _gable(side);
  }

  void _column(Point3 foot, double top) {
    final from = _scene.camera.project(foot);
    final to = _scene.camera.project((foot.$1, foot.$2, top));
    final width = _scene.camera.scaleAt(foot) * _unit * 0.23;
    final bounds = Rect.fromLTRB(
      math.min(from.dx, to.dx) - width,
      math.min(from.dy, to.dy),
      math.max(from.dx, to.dx) + width,
      math.max(from.dy, to.dy) + 1,
    );
    _scene.canvas.drawPath(
      Path()..addPolygon([
        from + Offset(-width, 0),
        from + Offset(width, 0),
        to + Offset(width, 0),
        to + Offset(-width, 0),
      ], true),
      Paint()
        ..shader = const LinearGradient(
          colors: [Colors.white, _cream, Color(0xFFBBA77E)],
        ).createShader(bounds),
    );
  }

  void _gable(int side) {
    const half = 1.95;
    const rise = 1.45;
    const end = _front + 0.35;
    final (nx, ny, _) = _at(side, 0, 1, 0);

    for (final way in const [-1, 1]) {
      _scene.face(
        [
          _at(side, _wall, half * way, _eaves),
          _at(side, end, half * way, _eaves),
          _at(side, end, 0, _eaves + rise),
          _at(side, _wall, 0, _eaves + rise),
        ],
        // Turned a quarter from the slope of the roof.
        (
          nx * way * rise * _rise,
          ny * way * rise * _rise,
          half * _unit * _unit,
        ),
        const Color(0xFF6F83B8),
      );
    }
    List<Point3> front(double inset) => [
      _at(side, end, -half + inset * 2.2, _eaves + inset),
      _at(side, end, half - inset * 2.2, _eaves + inset),
      _at(side, end, 0, _eaves + rise - inset * 1.1),
    ];
    _scene
      ..face(front(0), _normal(side), _cream)
      ..face(front(0.17), _normal(side), _slate);
  }

  void _dome() {
    const radius = 1.95 * _unit;
    const slateTop = 6.3 * _rise;
    const base = 6.6 * _rise;
    List<Point3> ring(double z) => [
      for (var i = 0; i < 32; i++)
        (
          radius * math.cos(i * math.pi / 16),
          radius * math.sin(i * math.pi / 16),
          z,
        ),
    ];

    _drum(ring(5.6 * _rise), ring(slateTop), _slate);
    _drum(ring(slateTop), ring(base), _cream);

    final center = _scene.camera.project((0, 0, base));
    final size = radius * _scene.camera.scaleAt((0, 0, base));
    final bounds = Rect.fromCircle(center: center, radius: size);
    // The outline of half a ball: an arc above, and its round base below.
    _scene.canvas
      ..drawPath(
        Path.combine(
          PathOperation.union,
          Path()
            ..addArc(bounds, math.pi, math.pi)
            ..close(),
          Path()
            ..addPolygon(ring(base).map(_scene.camera.project).toList(), true),
        ),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.38, -0.55),
            radius: 0.95,
            colors: [Color(0xFFF6E8BF), Color(0xFFD3BD89), Color(0xFFA18957)],
            stops: [0, 0.5, 1],
          ).createShader(bounds),
      )
      ..drawOval(
        Rect.fromCenter(
          center: center + Offset(-size * 0.42, -size * 0.55),
          width: size * 0.3,
          height: size * 0.2,
        ),
        Paint()..color = const Color(0xCCFFFFFF),
      );

    // Gold ball on top.
    const top = base + radius;
    final knob = Rect.fromCircle(
      center: _scene.camera.project((0, 0, top + 0.004)),
      radius: _scene.camera.scaleAt((0, 0, top)) * 0.013,
    );
    _scene.canvas.drawOval(
      knob,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [Color(0xFFFFF2B0), Color(0xFFF0A01A)],
        ).createShader(knob),
    );
  }

  /// A low round wall between two rings, lit from the left.
  void _drum(List<Point3> bottom, List<Point3> top, Color color) {
    for (var i = 0; i < bottom.length; i++) {
      final next = (i + 1) % bottom.length;
      final (x, y, _) = bottom[i];
      final (x2, y2, _) = bottom[next];
      _scene.face(
        [bottom[i], bottom[next], top[next], top[i]],
        (x + x2, y + y2, 0),
        color,
      );
    }
    _scene.polygon(top, color);
  }
}
