import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/player_pawn.dart';
import '../../domain/board_tile.dart';
import 'bank_painter.dart';
import 'board_camera.dart';
import 'pawn_model.dart';
import 'scene_canvas.dart';
import 'tile_models.dart';

/// Where a tile is, the colour of its sides, and what kind it is.
typedef TileBlock = ({Offset center, Color color, TileType type});

/// A pawn on the board, [lift] above its tile while it hops.
typedef PawnPlace = ({int playerIndex, Offset at, double lift, double height});

/// Everything below the tops of the tiles: the shadow, the thick board and the
/// sides of the raised tiles.
class BoardBasePainter extends CustomPainter {
  const BoardBasePainter({
    required this.camera,
    required this.tiles,
    required this.tileWidth,
    required this.tileHeight,
    required this.centerWidth,
  });

  static const thickness = 0.06;

  final BoardCamera camera;
  final List<TileBlock> tiles;
  final double tileWidth;
  final double tileHeight;
  final double centerWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = roundedSquare(Offset.zero, 1, 0.045);
    Path shadow(double grow, double z) => Path()
      ..addPolygon([
        for (final point in outline)
          camera.project((point.dx * grow, point.dy * grow, z)),
      ], true);
    canvas
      ..drawPath(
        shadow(1.01, -thickness / 2),
        Paint()
          ..color = const Color(0x805C7CFF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      )
      ..drawPath(
        shadow(0.99, -thickness * 1.7),
        Paint()
          ..color = const Color(0x99000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );

    final scene = SceneCanvas(canvas, camera)
      ..block(
        outline,
        -thickness,
        -thickness * 0.3,
        const Color(0xFF7F90B5),
        hasTop: false,
      )
      ..block(
        outline,
        -thickness * 0.3,
        0,
        const Color(0xFFDDE5F4),
        topColor: const Color(0xFFF1F4FB),
      )
      ..polygon([
        for (final point in roundedSquare(Offset.zero, centerWidth, 0.02))
          (point.dx, point.dy, 0),
      ], const Color(0xFF8FB3D1))
      ..polygon([
        for (final point in roundedSquare(
          Offset.zero,
          centerWidth - 0.012,
          0.016,
        ))
          (point.dx, point.dy, 0),
      ], const Color(0xFFB9D4E8));

    for (final tile in tiles) {
      scene.block(
        roundedSquare(tile.center, tileWidth, tileWidth * 0.1),
        0,
        tileHeight,
        Color.lerp(tile.color, Colors.black, 0.22)!,
        hasTop: false,
      );
    }
  }

  // The camera is a new one for every frame in which something moves.
  @override
  bool shouldRepaint(BoardBasePainter oldDelegate) => true;
}

/// Everything that stands on the board: the bank, the models on the tiles and
/// the pawns.
class BoardPiecesPainter extends CustomPainter {
  const BoardPiecesPainter({
    required this.camera,
    required this.pawns,
    required this.tiles,
    required this.tileWidth,
    required this.tileHeight,
  });

  final BoardCamera camera;
  final List<PawnPlace> pawns;
  final List<TileBlock> tiles;
  final double tileWidth;
  final double tileHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = SceneCanvas(canvas, camera);
    double nearness(Offset at) => camera.nearness((at.dx, at.dy, 0));

    final pieces = <({double nearness, VoidCallback paint})>[
      // The bank is at the centre.
      (nearness: 0, paint: BankModel(scene).paint),
      for (final tile in tiles)
        if (TileModels.has(tile.type))
          (
            // Pawns on the tile stand in front of its model.
            nearness: nearness(tile.center) - tileWidth / 2,
            paint: () => TileModels.paint(
              scene,
              tile.type,
              center: tile.center,
              ground: tileHeight,
              tileWidth: tileWidth,
            ),
          ),
      for (final pawn in pawns)
        (nearness: nearness(pawn.at), paint: () => _paintPawn(canvas, pawn)),
    ]..sort((a, b) => a.nearness.compareTo(b.nearness));
    for (final piece in pieces) {
      piece.paint();
    }
  }

  void _paintPawn(Canvas canvas, PawnPlace pawn) =>
      PawnModel(canvas, camera).paint(
        at: pawn.at,
        ground: tileHeight,
        lift: pawn.lift,
        height: pawn.height,
        colors: playerColors[pawn.playerIndex],
      );

  @override
  bool shouldRepaint(BoardPiecesPainter oldDelegate) => true;
}
