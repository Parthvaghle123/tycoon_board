import 'package:material_ui/material_ui.dart';

/// A group of board-game pawns, one per player.
class PawnsIllustration extends StatelessWidget {
  const PawnsIllustration({super.key, required this.count})
    : assert(count >= 2 && count <= 4);

  /// Light and dark shade of each player's colour.
  static const playerColors = [
    (Color(0xFFFF7A7A), Color(0xFFC4162F)),
    (Color(0xFFFFE27A), Color(0xFFE59A0C)),
    (Color(0xFF7CC4FF), Color(0xFF1B5FD0)),
    (Color(0xFF9CEB7F), Color(0xFF2C9A2E)),
  ];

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
    2: [Offset(38, 90), Offset(82, 90)],
    3: [Offset(60, 74), Offset(28, 91), Offset(92, 91)],
    4: [Offset(44, 72), Offset(76, 72), Offset(22, 91), Offset(98, 91)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final scale = count == 2 ? 1.2 : 1.0;
    for (final (i, position) in _positions[count]!.indexed) {
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..scale(scale);
      _pawn(canvas, PawnsIllustration.playerColors[i]);
      canvas.restore();
    }
  }

  /// Draws a pawn 34 wide and 66 tall whose base is centred on the origin.
  void _pawn(Canvas canvas, (Color, Color) colors) {
    final (light, dark) = colors;
    final shape = Path.combine(
      PathOperation.union,
      Path()
        ..moveTo(-5, -42)
        ..cubicTo(-5, -24, -15, -20, -16, -6)
        ..lineTo(16, -6)
        ..cubicTo(15, -20, 5, -24, 5, -42)
        ..close(),
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(0, -53), radius: 13))
        ..addRRect(RRect.fromLTRBR(-9, -43, 9, -38, const Radius.circular(2.5)))
        ..addRRect(RRect.fromLTRBR(-18, -9, 18, 3, const Radius.circular(5))),
    );

    canvas
      ..drawOval(
        const Rect.fromLTRB(-21, -3, 21, 9),
        Paint()
          ..color = const Color(0x59000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawPath(
        shape,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(
            colors: [light, dark],
            stops: const [0.15, 0.9],
          ).createShader(const Rect.fromLTRB(-18, -66, 18, 3)),
      )
      // Shine on the head.
      ..drawOval(
        const Rect.fromLTRB(-8, -62, -1, -54),
        Paint()..color = const Color(0x99FFFFFF),
      );
  }

  @override
  bool shouldRepaint(_PawnsPainter oldDelegate) => oldDelegate.count != count;
}
