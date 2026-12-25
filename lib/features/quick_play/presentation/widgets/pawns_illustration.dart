import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/player_pawn.dart';

/// A group of board-game pawns, one per player.
class PawnsIllustration extends StatelessWidget {
  const PawnsIllustration({super.key, required this.count})
    : assert(count >= 1 && count <= 4);

  final int count;

  @override
  Widget build(BuildContext context) => FittedBox(
    child: CustomPaint(
      size: const Size(120, 100),
      painter: _PawnsPainter(count),
    ),
  );
}

class _PawnsPainter extends CustomPainter {
  const _PawnsPainter(this.count);

  final int count;

  /// Centre of each pawn's base, back row first, on a 120 x 100 canvas.
  static const _positions = {
    1: [Offset(60, 90)],
    2: [Offset(38, 90), Offset(82, 90)],
    3: [Offset(60, 74), Offset(28, 91), Offset(92, 91)],
    4: [Offset(44, 72), Offset(76, 72), Offset(22, 91), Offset(98, 91)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final scale = count <= 2 ? 1.2 : 1.0;
    for (final (i, position) in _positions[count]!.indexed) {
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..scale(scale);
      paintPawn(canvas, playerColors[i]);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PawnsPainter oldDelegate) => oldDelegate.count != count;
}
