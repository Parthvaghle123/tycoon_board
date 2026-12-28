import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bank_painter.dart';
import 'board_camera.dart';
import 'mesh.dart';
import 'scene_canvas.dart';

/// The park in the middle of the board: paths over the lawn, trees, fountains
/// and gold coins around the bank.
class BoardPark {
  const BoardPark(this._scene);

  /// Leaves the tiles on the far side in sight behind the roof.
  static const _bankSize = 0.8;

  static const _paving = Color(0xFFF0E4C8);
  static const _pavingEdge = Color(0xFFD3BF94);

  static final _tree = _buildTree();
  static final _bush = _buildBush();
  static final _fountain = _buildFountain();
  static final _tallPile = _buildCoins(5);
  static final _smallPile = _buildCoins(3);

  /// In one quarter of the park; the others mirror it.
  static final List<(Mesh, Offset, double)> _quarter = [
    (_tree, const Offset(0.275, 0.272), 0.1),
    (_tree, const Offset(0.2, 0.292), 0.08),
    (_tree, const Offset(0.298, 0.195), 0.08),
    (_bush, const Offset(0.225, 0.235), 0.05),
    (_bush, const Offset(0.09, 0.32), 0.045),
    (_tallPile, const Offset(0.155, 0.225), 0.04),
    (_smallPile, const Offset(0.12, 0.247), 0.04),
  ];

  static final List<(Mesh, Offset, double)> _things = [
    for (final (mesh, at, size) in _quarter)
      for (final (x, y) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)])
        (mesh, Offset(at.dx * x, at.dy * y), size),
    (_fountain, const Offset(0, 0.255), 0.12),
    (_fountain, const Offset(0, -0.255), 0.12),
  ];

  final SceneCanvas _scene;

  void paint() {
    _paths();

    final camera = _scene.camera;
    double nearness(Offset at) => camera.nearness((at.dx, at.dy, 0));
    final things = [..._things]
      ..sort((a, b) => nearness(a.$2).compareTo(nearness(b.$2)));

    // Everything outside a side of the bank that can be seen is in front.
    bool isInFront(Offset at) =>
        at.dy.abs() > 0.12 &&
            camera.sees((0, 0.12 * at.dy.sign, 0), (0, at.dy.sign, 0)) ||
        at.dx.abs() > 0.23 &&
            camera.sees((0.23 * at.dx.sign, 0, 0), (at.dx.sign, 0, 0));
    void paintThings({required bool inFront}) {
      for (final (mesh, at, size) in things) {
        if (isInFront(at) != inFront) continue;
        _shadow(at, size);
        mesh.paint(_scene, (at.dx, at.dy, 0), size);
      }
    }

    paintThings(inFront: false);
    BankModel(
      SceneCanvas(_scene.canvas, BoardCamera.onModel(camera, _bankSize)),
    ).paint();
    paintThings(inFront: true);
  }

  void _shadow(Offset at, double size) {
    final foot = (at.dx, at.dy, 0.0);
    final width = size * _scene.camera.scaleAt(foot);
    _scene.canvas.drawOval(
      Rect.fromCenter(
        center:
            _scene.camera.project(foot) + Offset(width * 0.12, width * 0.05),
        width: width,
        height: width * 0.8 * math.cos(_scene.camera.tilt),
      ),
      Paint()..color = const Color(0x33103A18),
    );
  }

  void _paths() {
    // Mown stripes.
    for (var i = 0; i < 5; i++) {
      final left = -0.3465 + (i * 2 + 1) * 0.063;
      _flat(
        Rect.fromLTRB(left, -0.34, left + 0.063, 0.34),
        const Color(0xFF68BC4E),
      );
    }
    // The edges first, so that the paths run into each other.
    for (final (grow, color) in const [(0.006, _pavingEdge), (0.0, _paving)]) {
      _flat(
        const Rect.fromLTRB(-0.252, -0.15, 0.252, 0.15).inflate(grow),
        color,
      );
      _flat(
        const Rect.fromLTRB(-0.045, -0.341, 0.045, 0.341).inflate(grow),
        color,
      );
      _flat(
        const Rect.fromLTRB(-0.341, -0.04, 0.341, 0.04).inflate(grow),
        color,
      );
      for (final y in const [-0.255, 0.255]) {
        _scene.polygon([
          for (final p in _circle(0.082 + grow, 28)) (p.dx, y + p.dy, 0),
        ], color);
      }
    }
  }

  void _flat(Rect rect, Color color) => _scene.polygon([
    (rect.left, rect.top, 0),
    (rect.right, rect.top, 0),
    (rect.right, rect.bottom, 0),
    (rect.left, rect.bottom, 0),
  ], color);

  static List<Offset> _circle(double radius, int sides) => [
    for (var i = 0; i < sides; i++)
      Offset.fromDirection(i * 2 * math.pi / sides, radius),
  ];

  /// The outline of a ball, from its lowest point to its top.
  static List<Offset> _ball(double radius, double z) => [
    for (var i = 0; i <= 6; i++)
      Offset(
        i == 6 ? 0 : radius * math.cos(-0.9 + i * (0.9 + math.pi / 2) / 6),
        z + radius * math.sin(-0.9 + i * (0.9 + math.pi / 2) / 6),
      ),
  ];

  static Mesh _buildTree() => Mesh()
    ..round(
      const [Offset(0.08, 0), Offset(0.06, 0.3)],
      const Color(0xFF8A5530),
      sides: 8,
    )
    ..layer = 1
    ..round(_ball(0.36, 0.52), const Color(0xFF2F9A46), sides: 12)
    ..layer = 2
    ..round(_ball(0.24, 0.83), const Color(0xFF4DB955), sides: 12);

  static Mesh _buildBush() =>
      Mesh()..round(_ball(0.45, 0.32), const Color(0xFF3DA54C), sides: 12);

  static Mesh _buildFountain() {
    const stone = Color(0xFFE8ECF6);
    const water = Color(0xFF56BDF2);
    return Mesh()
      ..block(_circle(0.5, 24), 0, 0.12, stone, topColor: Colors.white)
      ..layer = 1
      ..block(_circle(0.42, 24), 0.12, 0.125, water)
      ..layer = 2
      ..round(const [Offset(0.09, 0.12), Offset(0.06, 0.34)], stone, sides: 10)
      ..layer = 3
      ..round(const [Offset(0.06, 0.34), Offset(0.24, 0.42)], stone, sides: 18)
      ..layer = 4
      ..block(_circle(0.19, 18), 0.42, 0.425, water)
      ..layer = 5
      ..round(
        const [Offset(0.05, 0.42), Offset(0.035, 0.55), Offset(0, 0.62)],
        const Color(0xFFC9ECFF),
        sides: 8,
        isBright: true,
      );
  }

  static Mesh _buildCoins(int count) {
    const height = 0.23;
    final mesh = Mesh();
    for (var coin = 0; coin < count; coin++) {
      mesh
        ..layer = coin
        ..block(
          _circle(0.48, 18),
          coin * height,
          (coin + 1) * height,
          coin.isEven ? const Color(0xFFF5B21F) : const Color(0xFFD18A12),
          topColor: const Color(0xFFFFC93C),
        );
    }
    return mesh
      ..layer = count
      ..block(
        _circle(0.3, 18),
        count * height,
        count * height + 0.01,
        const Color(0xFFFFE07A),
      );
  }
}
