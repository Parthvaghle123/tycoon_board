import 'package:material_ui/material_ui.dart';

/// Light and dark shade of each player's colour.
const playerColors = [
  (Color(0xFFFF7A7A), Color(0xFFC4162F)),
  (Color(0xFFFFE27A), Color(0xFFE59A0C)),
  (Color(0xFF7CC4FF), Color(0xFF1B5FD0)),
  (Color(0xFF9CEB7F), Color(0xFF2C9A2E)),
];

/// Draws a pawn 34 wide and 66 tall whose base is centred on the origin.
void paintPawn(Canvas canvas, (Color, Color) colors) {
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

/// One board-game pawn in the colour of the given player.
class PlayerPawn extends StatelessWidget {
  const PlayerPawn({
    super.key,
    required this.playerIndex,
    required this.height,
  });

  final int playerIndex;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(height * 0.58, height),
    painter: _PlayerPawnPainter(playerIndex),
  );
}

class _PlayerPawnPainter extends CustomPainter {
  const _PlayerPawnPainter(this.playerIndex);

  final int playerIndex;

  @override
  void paint(Canvas canvas, Size size) {
    // The pawn is 66 tall; the rest is room for its outline and shadow.
    canvas
      ..scale(size.height / 78)
      ..translate(size.width / size.height * 39, 69);
    paintPawn(canvas, playerColors[playerIndex]);
  }

  @override
  bool shouldRepaint(_PlayerPawnPainter oldDelegate) =>
      oldDelegate.playerIndex != playerIndex;
}
