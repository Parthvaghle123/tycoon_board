import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/board_tile.dart';
import 'board_camera.dart';
import 'mesh.dart';
import 'scene_canvas.dart';

/// The small 3D models that stand on the tiles that are not cities. A tile is
/// 1 wide in their space.
abstract final class TileModels {
  static final Map<TileType, Mesh> _models = {
    TileType.harbor: _sailboat(),
    TileType.railway: _train(),
    TileType.electricity: _bulb(),
    TileType.airport: _plane(),
    TileType.jail: _jail(),
    TileType.auction: _gavel(),
  };

  /// Size of each model, and how far in front of the middle of its tile it
  /// stands, so that it covers neither the name nor the price.
  static const _places = {
    TileType.harbor: (0.92, 0.07),
    TileType.railway: (0.76, 0.09),
    TileType.electricity: (0.9, 0.09),
    TileType.airport: (0.8, 0),
    TileType.jail: (1.0, -0.14),
    TileType.auction: (1.0, -0.1),
  };

  static bool has(TileType type) => _models.containsKey(type);

  /// Paints the model of a tile around [center]. The tile's name and price
  /// always face the viewer, so the model moves to where they leave room.
  static void paint(
    SceneCanvas scene,
    TileType type, {
    required Offset center,
    required double ground,
    required double tileWidth,
  }) {
    final camera = scene.camera;
    final towardsViewer = Offset(math.sin(camera.yaw), math.cos(camera.yaw));
    final (size, offset) = _places[type]!;
    final at = center + towardsViewer * (tileWidth * offset);
    final foot = (at.dx, at.dy, ground);

    final width = tileWidth * camera.scaleAt(foot);
    final shadow = Rect.fromCenter(
      center: camera.project(foot) + Offset(width * 0.05, width * 0.03),
      width: width * 0.66,
      height: width * 0.36 * math.cos(camera.tilt),
    );
    scene.canvas.drawOval(
      shadow,
      Paint()
        ..color = type == TileType.electricity
            ? const Color(0xB3FFC928)
            : const Color(0x66101A3A)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 0.05),
    );
    _models[type]!.paint(scene, foot, tileWidth * size);

    if (type == TileType.electricity) {
      final shine = camera.project((
        foot.$1,
        foot.$2,
        ground + 0.36 * size * tileWidth,
      ));
      scene.canvas.drawOval(
        Rect.fromCenter(
          center: shine + Offset(-width * 0.06, -width * 0.05),
          width: width * 0.09,
          height: width * 0.07,
        ),
        Paint()..color = const Color(0xE6FFFFFF),
      );
    }
  }

  static List<Offset> _circle(double radius, {Offset center = Offset.zero}) => [
    for (var i = 0; i < 16; i++)
      center + Offset.fromDirection(i * math.pi / 8, radius),
  ];

  static Mesh _sailboat() {
    const hull = Color(0xFFE2552B);
    List<Offset> outline(double length, double width) => [
      Offset(-length, -width * 0.7),
      Offset(length * 0.35, -width),
      Offset(length, 0),
      Offset(length * 0.35, width),
      Offset(-length, width * 0.7),
    ];
    return Mesh()
      ..block(
        [for (final p in _circle(1)) Offset(p.dx * 0.36, p.dy * 0.17)],
        0,
        0.015,
        const Color(0xFF2D8FE0),
        topColor: const Color(0xFF5DB8F5),
      )
      ..layer = 1
      ..loft(outline(0.21, 0.06), 0.015, outline(0.29, 0.1), 0.1, hull)
      ..block(
        outline(0.3, 0.105),
        0.1,
        0.125,
        Colors.white,
        topColor: const Color(0xFFC98A4B),
      )
      ..layer = 2
      ..box(
        const Rect.fromLTRB(-0.012, -0.012, 0.012, 0.012),
        0.125,
        0.57,
        const Color(0xFF7A4A22),
      )
      ..plate(
        const [Offset(-0.02, 0.15), Offset(-0.02, 0.56), Offset(-0.27, 0.15)],
        0,
        const Color(0xFF2F86EA),
      )
      ..plate(
        const [Offset(0.02, 0.15), Offset(0.02, 0.5), Offset(0.25, 0.15)],
        0,
        const Color(0xFFFFB52E),
      )
      ..turn(-0.12);
  }

  static Mesh _train() {
    const red = Color(0xFFE23B34);
    const dark = Color(0xFF2B3354);
    const gold = Color(0xFFFFC42E);
    // Wheels turn on an axis across the train.
    void wheel(Mesh mesh, double x, double radius, double side) => mesh.round(
      [Offset(radius, side * 0.12 - 0.02), Offset(radius, side * 0.12 + 0.02)],
      dark,
      at: (u, v, along) => (x + u, along, 0.03 + radius + v),
      sides: 12,
    );

    final mesh = Mesh();
    for (var i = 0; i < 6; i++) {
      final x = -0.3 + i * 0.12;
      mesh.box(
        Rect.fromLTRB(x - 0.025, -0.16, x + 0.025, 0.16),
        0,
        0.015,
        const Color(0xFF8A5A33),
      );
    }
    mesh.layer = 1;
    for (final y in const [-0.1, 0.1]) {
      mesh.box(
        Rect.fromLTRB(-0.35, y - 0.012, 0.35, y + 0.012),
        0.015,
        0.03,
        const Color(0xFF9AA5C0),
      );
    }
    mesh.layer = 2;
    for (final side in const [-1.0, 1.0]) {
      wheel(mesh, -0.17, 0.065, side);
      wheel(mesh, 0.02, 0.05, side);
      wheel(mesh, 0.16, 0.05, side);
    }
    mesh.box(const Rect.fromLTRB(-0.28, -0.1, 0.27, 0.1), 0.07, 0.13, dark);
    mesh
      ..layer = 3
      // The boiler lies along the train.
      ..round(
        const [Offset(0.095, -0.08), Offset(0.095, 0.24), Offset(0.075, 0.27)],
        red,
        at: (u, v, along) => (along, u, 0.215 + v),
      )
      ..box(const Rect.fromLTRB(-0.28, -0.12, -0.06, 0.12), 0.13, 0.38, red);
    for (final side in const [0, 2]) {
      mesh.panel(side, 0.122, -0.25, -0.09, 0.24, 0.34, gold);
    }
    // Side 2 counts the other way round.
    mesh
      ..panel(2, 0.123, 0.09, 0.25, 0.24, 0.34, gold)
      ..layer = 4
      ..box(const Rect.fromLTRB(-0.31, -0.145, -0.03, 0.145), 0.38, 0.42, dark)
      ..round(
        const [Offset(0.03, 0.29), Offset(0.035, 0.37), Offset(0.055, 0.42)],
        dark,
        at: (u, v, along) => (0.17 + u, v, along),
      )
      ..round(
        const [Offset(0.04, 0.29), Offset(0.035, 0.335), Offset(0, 0.35)],
        gold,
        at: (u, v, along) => (0.04 + u, v, along),
      );
    return mesh..turn(-0.42);
  }

  static Mesh _bulb() {
    const metal = Color(0xFFA9B4CE);
    return Mesh()
      ..round(const [
        Offset(0.05, 0),
        Offset(0.085, 0.02),
        Offset(0.075, 0.04),
        Offset(0.09, 0.06),
        Offset(0.08, 0.08),
        Offset(0.092, 0.1),
        Offset(0.085, 0.13),
      ], metal)
      ..layer = 1
      ..round(
        [
          const Offset(0.085, 0.13),
          const Offset(0.1, 0.17),
          for (var i = 0; i <= 9; i++)
            Offset(
              0.17 * math.cos(-0.75 + i * (0.75 + math.pi / 2) / 9),
              0.33 + 0.17 * math.sin(-0.75 + i * (0.75 + math.pi / 2) / 9),
            ),
        ],
        const Color(0xFFFFC928),
        sides: 20,
        isBright: true,
      );
  }

  static Mesh _plane() {
    const orange = Color(0xFFFF8A2A);
    const wing = Color(0xFFE8541E);
    const height = 0.11;
    final mesh = Mesh();
    // The nose points along x.
    for (final side in const [-1.0, 1.0]) {
      mesh
        ..block(
          [
            Offset(0.1, side * 0.03),
            Offset(-0.09, side * 0.35),
            Offset(-0.17, side * 0.35),
            Offset(-0.08, side * 0.03),
          ],
          height - 0.02,
          height + 0.005,
          wing,
        )
        ..block(
          [
            Offset(-0.22, side * 0.02),
            Offset(-0.3, side * 0.14),
            Offset(-0.35, side * 0.14),
            Offset(-0.31, side * 0.02),
          ],
          height,
          height + 0.02,
          wing,
        );
    }
    return mesh
      ..layer = 1
      ..round(
        const [
          Offset(0.015, -0.36),
          Offset(0.04, -0.26),
          Offset(0.06, -0.12),
          Offset(0.062, 0.2),
          Offset(0.05, 0.28),
          Offset(0.025, 0.34),
          Offset(0, 0.355),
        ],
        orange,
        at: (u, v, along) => (along, u, height + v),
      )
      ..layer = 2
      ..round(
        const [Offset(0.042, 0.2), Offset(0.036, 0.26), Offset(0.01, 0.3)],
        const Color(0xFF3FA7F5),
        at: (u, v, along) => (along, u, height + 0.03 + v),
      )
      ..plate(
        const [
          Offset(-0.2, height + 0.04),
          Offset(-0.33, height + 0.17),
          Offset(-0.38, height + 0.17),
          Offset(-0.34, height + 0.01),
        ],
        0,
        wing,
      )
      ..turn(-0.75);
  }

  static Mesh _jail() {
    const stone = Color(0xFF8F9BBA);
    const steel = Color(0xFFE6ECF8);
    const x = 0.31;
    const y = 0.13;
    final mesh = Mesh()
      ..box(
        const Rect.fromLTRB(-0.35, -0.17, 0.35, 0.17),
        0,
        0.05,
        stone,
        topColor: const Color(0xFFB4BED6),
      )
      ..layer = 1
      ..box(
        const Rect.fromLTRB(-x, -y, x, y),
        0.05,
        0.44,
        const Color(0xFF1C2444),
      )
      ..layer = 2;
    for (var side = 0; side < 4; side++) {
      final out = (side.isEven ? y : x) + 0.001;
      final half = side.isEven ? x : y;
      // Stone posts on both ends, and steel bars between them.
      for (final way in const [-1, 1]) {
        final a = half * way;
        final b = (half - 0.055) * way;
        mesh.panel(
          side,
          out,
          math.min(a, b),
          math.max(a, b),
          0.05,
          0.44,
          stone,
        );
      }
      final bars = side.isEven ? 6 : 2;
      final gap = (half - 0.055) * 2 / (bars + 1);
      for (var i = 1; i <= bars; i++) {
        final at = -half + 0.055 + gap * i;
        mesh.panel(side, out, at - 0.019, at + 0.019, 0.05, 0.44, steel);
      }
    }
    // The lock.
    return mesh
      ..layer = 3
      ..panel(0, 0.132, -0.065, 0.065, 0.17, 0.3, const Color(0xFFFFC42E))
      ..panel(0, 0.133, -0.018, 0.018, 0.2, 0.27, const Color(0xFF5A3A08))
      ..layer = 4
      ..box(
        const Rect.fromLTRB(-0.35, -0.17, 0.35, 0.17),
        0.44,
        0.5,
        const Color(0xFF4C6FB8),
        topColor: const Color(0xFF6E92DB),
      )
      ..turn(-0.2);
  }

  static Mesh _gavel() {
    const wood = Color(0xFF9A5426);
    const gold = Color(0xFFFFC42E);
    const height = 0.2;
    // The head lies along x, and the handle along y.
    Point3 head(double u, double v, double along) =>
        (along, -0.1 + u, height + v);
    return Mesh()
      ..round(
        const [Offset(0.2, 0), Offset(0.2, 0.04), Offset(0.17, 0.06)],
        const Color(0xFF6B3515),
        at: (u, v, along) => (u, -0.1 + v, along),
        sides: 18,
      )
      ..layer = 1
      ..round(
        const [Offset(0.024, -0.02), Offset(0.03, 0.3), Offset(0.02, 0.33)],
        const Color(0xFFB9703A),
        at: (u, v, along) => (u, along, height + v),
        sides: 10,
      )
      ..layer = 2
      ..round(const [Offset(0.085, -0.12), Offset(0.085, 0.12)], wood, at: head)
      ..round(
        const [Offset(0.105, -0.19), Offset(0.105, -0.12)],
        wood,
        at: head,
      )
      ..round(const [Offset(0.105, 0.12), Offset(0.105, 0.19)], wood, at: head)
      ..round(
        const [Offset(0.095, -0.12), Offset(0.095, -0.09)],
        gold,
        at: head,
      )
      ..round(const [Offset(0.095, 0.09), Offset(0.095, 0.12)], gold, at: head)
      ..turn(-0.6);
  }
}
