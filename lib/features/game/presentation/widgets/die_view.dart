import 'package:material_ui/material_ui.dart';

/// A white 3D die. Tumbles while [isRolling].
class DieView extends StatelessWidget {
  const DieView({
    super.key,
    required this.value,
    required this.isRolling,
    required this.size,
  });

  final int value;
  final bool isRolling;
  final double size;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 80);
    return Semantics(
      label: 'Die showing $value',
      child: AnimatedScale(
        duration: duration,
        scale: isRolling ? 0.9 : 1,
        child: AnimatedRotation(
          duration: duration,
          turns: isRolling ? (value - 3.5) * 0.06 : 0,
          child: CustomPaint(
            size: Size.square(size),
            painter: _DiePainter(value),
          ),
        ),
      ),
    );
  }
}

class _DiePainter extends CustomPainter {
  const _DiePainter(this.value);

  final int value;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in a 100 x 100 space: a 92 wide block with its side below.
    canvas.scale(size.width / 100);
    const block = Rect.fromLTWH(4, 0, 92, 92);
    const face = Rect.fromLTWH(10, 5, 80, 80);
    RRect rounded(Rect rect, double radius) =>
        RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas
      ..drawRRect(
        rounded(block.translate(0, 13), 24),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawRRect(
        rounded(block.translate(0, 8), 24),
        Paint()..color = const Color(0xFF7F8AB5),
      )
      ..drawRRect(
        rounded(block, 24),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFBFC8E4)],
          ).createShader(block),
      )
      ..drawRRect(
        rounded(face, 20),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF3F5FC), Colors.white],
          ).createShader(face),
      );

    const d = 23.0;
    for (final offset in [
      if (value.isOdd) Offset.zero,
      if (value > 1) ...const [Offset(-d, -d), Offset(d, d)],
      if (value > 3) ...const [Offset(d, -d), Offset(-d, d)],
      if (value == 6) ...const [Offset(-d, 0), Offset(d, 0)],
    ]) {
      _pip(canvas, face.center + offset);
    }
  }

  /// A hollow in the face: dark at the top, with a lit lower rim.
  void _pip(Canvas canvas, Offset center) {
    final radius = value == 1 ? 14.0 : 9.0;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..drawCircle(
        center + const Offset(0, 1.5),
        radius,
        Paint()..color = const Color(0xFFC9D1EA),
      )
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: value == 1
                ? const [Color(0xFFB3151F), Color(0xFFF2505A)]
                : const [Color(0xFF11163A), Color(0xFF3D4684)],
          ).createShader(bounds),
      );
  }

  @override
  bool shouldRepaint(_DiePainter oldDelegate) => oldDelegate.value != value;
}
