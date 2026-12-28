import 'package:material_ui/material_ui.dart';

/// Draws a gold dollar coin, 28 wide, around the origin.
abstract final class BonusCoin {
  static const width = 28.0;

  static final _dollar = TextPainter(
    text: const TextSpan(
      text: r'$',
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontSize: 20,
        height: 1,
        fontWeight: FontWeight.w800,
        color: Color(0xFF9A5206),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  static final _gold = const RadialGradient(
    center: Alignment(-0.3, -0.4),
    colors: [Color(0xFFFFF3B0), Color(0xFFFFC93C), Color(0xFFF0A01A)],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 12));

  static void paint(Canvas canvas) {
    canvas
      ..drawCircle(
        const Offset(0, 3),
        14,
        Paint()
          ..color = const Color(0x59000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawCircle(Offset.zero, 14, Paint()..color = const Color(0xFFB8690C))
      ..drawCircle(Offset.zero, 12.4, Paint()..shader = _gold)
      ..drawCircle(
        Offset.zero,
        9.8,
        Paint()
          ..color = const Color(0x80C47A10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    _dollar.paint(canvas, Offset(-_dollar.width / 2, -_dollar.height / 2));
  }
}
