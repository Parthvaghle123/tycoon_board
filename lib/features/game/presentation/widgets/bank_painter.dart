import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';
import 'scene_canvas.dart';

/// The bank in the middle of the board: columns all the way round, its name
/// on every side, and a gable with a gold coin at the front and at the back.
class BankModel {
  const BankModel(this._scene);

  static const _stone = Color(0xFFF3F5FA);
  static const _wallColor = Color(0xFFC3CCDF);
  static const _navy = Color(0xFF24407F);
  static const _roof = Color(0xFF3566C4);
  static const _glass = Color(0xFF4FB4E6);
  static const _steel = Color(0xFFA9B4C6);
  static const _darkSteel = Color(0xFF4C5872);
  static const _gold = Color(0xFFFFC93C);
  static const _darkGold = Color(0xFFD18A12);

  // Half the width and depth of the walls, on the board.
  static const _halfWidth = 0.225;
  static const _halfDepth = 0.1;

  /// How far the columns and the steps stand out from the walls.
  static const _columnsOut = 0.018;
  static const _stepsOut = 0.036;

  // Heights.
  static const _plaza = 0.012;
  static const _floor = 0.036;
  static const _beam = 0.152;
  static const _cornice = 0.222;
  static const _eaves = 0.229;
  static const _ridge = 0.32;

  /// The roof hardly stands out from the beam, or it would hide the name from
  /// above.
  static const _beamOut = 0.032;
  static const _eavesOut = 0.036;

  static final _name = _text('BANK', _gold, letterSpacing: 14);
  static final _dollar = _text(r'$', const Color(0xFFA86400));

  final SceneCanvas _scene;

  static TextPainter _text(String text, Color color, {double? letterSpacing}) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Baloo2',
            fontSize: 100,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: letterSpacing,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  void paint() {
    _ground();
    final visible = [
      for (var side = 0; side < 4; side++)
        if (_isVisible(side)) side,
    ];

    // What stands at a corner is in front of the bank when either of the sides
    // that meet there can be seen.
    bool isInFront(double x, double y) =>
        visible.contains(y > 0 ? 0 : 2) || visible.contains(x > 0 ? 1 : 3);
    const corners = [(1.0, 1.0), (-1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)];
    for (final (x, y) in corners) {
      if (!isInFront(x, y)) _coins(x, y);
    }

    for (var step = 0; step < 3; step++) {
      const height = (_floor - _plaza) / 3;
      _slab(
        _stepsOut + (2 - step) * 0.013,
        _plaza + step * height,
        _plaza + (step + 1) * height,
        const Color(0xFFD5DBE8),
        top: const Color(0xFFE9EDF5),
      );
    }

    _slab(0, _floor, _beam, _wallColor);
    for (final side in visible) {
      side.isEven ? _entrance(side) : _sideWindows(side);
    }
    _columns(visible);

    // The beam with the name, and the cornice on it.
    _slab(_beamOut, _beam, _cornice, _navy);
    for (final side in visible) {
      _sign(side);
    }
    _slab(_eavesOut, _cornice, _eaves, _stone);
    _gable();

    for (final (x, y) in corners) {
      if (isInFront(x, y)) _coins(x, y);
    }
  }

  /// Distance of a wall from the centre.
  static double _out(int side) => side.isEven ? _halfDepth : _halfWidth;

  /// Half the length of a wall.
  static double _half(int side) => side.isEven ? _halfWidth : _halfDepth;

  /// A point of one of the four sides: how far [out] from its wall, how far
  /// [along] the wall to the right, and how high. Side 0 is the front.
  static Point3 _at(int side, double out, double along, double z) {
    final distance = _out(side) + out;
    return switch (side) {
      0 => (along, distance, z),
      1 => (distance, -along, z),
      2 => (-along, -distance, z),
      _ => (-distance, along, z),
    };
  }

  static Point3 _normal(int side) => switch (side) {
    0 => (0, 1, 0),
    1 => (1, 0, 0),
    2 => (0, -1, 0),
    _ => (-1, 0, 0),
  };

  bool _isVisible(int side) =>
      _scene.camera.sees(_at(side, 0, 0, 0), _normal(side));

  /// A block as large as the walls, and [grow] larger on every side.
  void _slab(double grow, double z0, double z1, Color color, {Color? top}) =>
      _scene.block(
        [
          for (final (x, y) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)])
            Offset(x * (_halfWidth + grow), y * (_halfDepth + grow)),
        ],
        z0,
        z1,
        color,
        topColor: top,
      );

  void _ground() {
    _scene.block(
      roundedSquare(Offset.zero, 0.61, 0.03),
      0,
      _plaza,
      const Color(0xFF8C98B4),
      topColor: const Color(0xFFCBD3E3),
    );
    // Lawns on both sides of the way to each entrance.
    for (final (x, y) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)]) {
      _scene.block(
        [
          for (final corner in roundedSquare(Offset.zero, 1, 0.12))
            Offset(x * 0.188 + corner.dx * 0.19, y * 0.247 + corner.dy * 0.074),
        ],
        _plaza,
        _plaza + 0.005,
        const Color(0xFF63A537),
        topColor: const Color(0xFF86C84A),
      );
    }
  }

  void _panel(
    int side,
    double out,
    double left,
    double right,
    double z0,
    double z1,
    Color color,
  ) => _scene.face(
    [
      _at(side, out, left, z0),
      _at(side, out, right, z0),
      _at(side, out, right, z1),
      _at(side, out, left, z1),
    ],
    _normal(side),
    color,
  );

  void _window(int side, double along) {
    _panel(side, 0, along - 0.025, along + 0.025, 0.05, 0.138, _stone);
    _panel(side, 0, along - 0.019, along + 0.019, 0.056, 0.132, _glass);
    _panel(side, 0, along - 0.002, along + 0.002, 0.056, 0.132, _stone);
  }

  void _sideWindows(int side) {
    for (final along in const [-0.082, 0.0, 0.082]) {
      _window(side, along);
    }
  }

  /// The round door of the vault, between windows.
  void _entrance(int side) {
    for (final along in const [-0.18, -0.108, 0.108, 0.18]) {
      _window(side, along);
    }
    const z = 0.08;
    _panel(side, 0, -0.055, 0.055, _floor, 0.146, _darkSteel);
    _disc(side, 0, z, 0.043, _stone);
    _disc(side, 0, z, 0.037, _steel);
    _disc(side, 0, z, 0.026, _darkSteel);
    // The wheel that opens it.
    for (var spoke = 0; spoke < 3; spoke++) {
      final way = Offset.fromDirection(spoke * math.pi / 3 + 0.3, 0.023);
      final across = Offset.fromDirection(
        spoke * math.pi / 3 + 0.3 + math.pi / 2,
        0.0028,
      );
      _scene.polygon([
        for (final p in [
          way + across,
          way - across,
          -way - across,
          -way + across,
        ])
          _at(side, 0, p.dx, z + p.dy),
      ], _gold);
    }
    _disc(side, 0, z, 0.009, _gold);
  }

  /// A flat circle on a side.
  void _disc(int side, double out, double z, double radius, Color color) =>
      _scene.face(
        [
          for (var i = 0; i < 28; i++)
            _at(
              side,
              out,
              radius * math.cos(i * math.pi / 14),
              z + radius * math.sin(i * math.pi / 14),
            ),
        ],
        _normal(side),
        color,
      );

  void _columns(List<int> visible) {
    // The corners belong to two sides, but have only one column.
    final feet = <Point3>{
      for (final side in visible)
        for (final along
            in side.isEven
                ? const [-1.0, -0.64, -0.3, 0.3, 0.64, 1.0]
                : const [-1.0, -0.34, 0.34, 1.0])
          _at(side, _columnsOut, along * (_half(side) + _columnsOut), _floor),
    }.toList();
    final camera = _scene.camera;
    feet.sort((a, b) => camera.nearness(a).compareTo(camera.nearness(b)));
    for (final foot in feet) {
      _column(foot);
    }
  }

  void _column(Point3 foot) {
    void plinth(double z0, double z1) => _scene.block(
      roundedSquare(Offset(foot.$1, foot.$2), 0.028, 0.002),
      z0,
      z1,
      _stone,
      topColor: Colors.white,
    );

    plinth(_floor, _floor + 0.007);
    final camera = _scene.camera;
    final from = camera.project((foot.$1, foot.$2, _floor + 0.007));
    final to = camera.project((foot.$1, foot.$2, _beam - 0.007));
    final width = camera.scaleAt(foot) * 0.01;
    _scene.canvas.drawPath(
      Path()..addPolygon([
        from + Offset(-width, 0),
        from + Offset(width, 0),
        to + Offset(width, 0),
        to + Offset(-width, 0),
      ], true),
      Paint()
        ..shader =
            const LinearGradient(
              colors: [Colors.white, Color(0xFFEDF0F7), Color(0xFF97A3BD)],
            ).createShader(
              Rect.fromLTRB(
                math.min(from.dx, to.dx) - width,
                math.min(from.dy, to.dy),
                math.max(from.dx, to.dx) + width,
                math.max(from.dy, to.dy) + 1,
              ),
            ),
    );
    plinth(_beam - 0.007, _beam);
  }

  void _sign(int side) => _write(
    _name,
    side,
    out: _beamOut,
    z: (_beam + _cornice) / 2 - 0.006,
    size: 0.072,
  );

  /// Writes on a side, in the middle of it at height [z].
  void _write(
    TextPainter text,
    int side, {
    required double out,
    required double z,
    required double size,
  }) {
    final unit = size / 100;
    final (x0, y0, _) = _at(side, out, 0, 0);
    final (x1, y1, _) = _at(side, out, unit, 0);
    _scene.canvas
      ..save()
      ..transform(
        _scene.camera.plane((x0, y0, z), (x1 - x0, y1 - y0, 0), (
          0,
          0,
          -unit,
        )).storage,
      );
    // Letter spacing also follows the last letter.
    final spacing = text.text?.style?.letterSpacing ?? 0;
    text.paint(
      _scene.canvas,
      Offset(-(text.width - spacing) / 2, -text.height / 2),
    );
    _scene.canvas.restore();
  }

  /// The roof, with its ridge from the front to the back.
  void _gable() {
    const half = _halfWidth + _eavesOut;
    const end = _halfDepth + _eavesOut;
    const rise = _ridge - _eaves;

    for (final way in const [-1.0, 1.0]) {
      // [down] is 0 at the ridge and 1 at the eaves.
      Point3 at(double down, double y) =>
          (way * half * down, y, _ridge - rise * down);
      void strip(double from, double to, double y0, double y1, Color color) =>
          _scene.face(
            [at(from, y0), at(to, y0), at(to, y1), at(from, y1)],
            (way * rise, 0, half),
            color,
          );

      strip(0, 1, -end, end, _stone);
      strip(0.03, 0.94, -end + 0.014, end - 0.014, _roof);
      for (var seam = 1; seam < 8; seam++) {
        final y = -end + 0.014 + seam * (end - 0.014) / 4;
        strip(0.03, 0.94, y - 0.0015, y + 0.0015, const Color(0xFF2A54A8));
      }
    }

    for (final side in const [0, 2]) {
      if (!_isVisible(side)) continue;
      void triangle(double inset, Color color) => _scene.face(
        [
          _at(side, _eavesOut, -half + inset * 4, _eaves + inset),
          _at(side, _eavesOut, half - inset * 4, _eaves + inset),
          _at(side, _eavesOut, 0, _ridge - inset * 1.3),
        ],
        _normal(side),
        color,
      );
      triangle(0, _stone);
      triangle(0.008, _navy);
      const z = _eaves + 0.037;
      _disc(side, _eavesOut, z, 0.032, _darkGold);
      _disc(side, _eavesOut, z, 0.027, _gold);
      _write(_dollar, side, out: _eavesOut, z: z, size: 0.052);
    }
  }

  /// Piles of gold coins at a corner of the plaza.
  void _coins(double x, double y) {
    final piles = [
      (Offset(x * 0.262, y * 0.236), 5),
      (Offset(x * 0.226, y * 0.254), 3),
    ];
    double nearness(Offset at) => _scene.camera.nearness((at.dx, at.dy, 0));
    piles.sort((a, b) => nearness(a.$1).compareTo(nearness(b.$1)));
    for (final (center, count) in piles) {
      for (var coin = 0; coin < count; coin++) {
        final bottom = _plaza + 0.005 + coin * 0.009;
        _scene.block(
          [
            for (var i = 0; i < 20; i++)
              center + Offset.fromDirection(i * math.pi / 10, 0.019),
          ],
          bottom,
          bottom + 0.009,
          coin.isEven ? const Color(0xFFF5B21F) : _darkGold,
          topColor: _gold,
        );
      }
      final top = _plaza + 0.005 + count * 0.009;
      _scene.polygon([
        for (var i = 0; i < 20; i++)
          switch (center + Offset.fromDirection(i * math.pi / 10, 0.012)) {
            Offset(:final dx, :final dy) => (dx, dy, top),
          },
      ], const Color(0xFFFFE07A));
    }
  }
}
