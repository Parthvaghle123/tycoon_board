import 'package:material_ui/material_ui.dart';

enum FaceMood { sad, neutral }

/// Glossy yellow emoji face, drawn so it looks the same on every phone.
class FaceEmoji extends StatelessWidget {
  const FaceEmoji({super.key, required this.mood, required this.size});

  final FaceMood mood;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _FacePainter(mood));
}

class _FacePainter extends CustomPainter {
  const _FacePainter(this.mood);

  static const _ink = Color(0xFF5A2A08);

  final FaceMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in a 100 x 100 space around a centre at (50, 48).
    canvas.scale(size.width / 100);
    const center = Offset(50, 48);
    final face = Rect.fromCircle(center: center, radius: 44);

    canvas
      ..drawCircle(
        center + const Offset(0, 5),
        44,
        Paint()..color = const Color(0xFFA5561E),
      )
      ..drawCircle(
        center,
        44,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.45),
            radius: 0.95,
            colors: [Color(0xFFFFF08A), Color(0xFFFFCB2E), Color(0xFFF49B14)],
            stops: [0, 0.55, 1],
          ).createShader(face),
      )
      ..drawOval(
        const Rect.fromLTWH(26, 8, 34, 14),
        Paint()..color = const Color(0x8CFFFFFF),
      );

    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(center.dx, 0)
        ..scale(side, 1);
      _eye(canvas);
      canvas.restore();
    }
    _mouth(canvas);
    if (mood == FaceMood.sad) {
      _tear(canvas, const Offset(24, 57), 1);
      _tear(canvas, const Offset(76, 56), 0.7);
    }
  }

  /// Paints the right eye and eyebrow, with x measured from the face's middle.
  void _eye(Canvas canvas) {
    final isSad = mood == FaceMood.sad;
    canvas
      ..drawOval(
        Rect.fromCenter(center: const Offset(17, 45), width: 13, height: 17),
        Paint()..color = _ink,
      )
      ..drawCircle(const Offset(15, 41), 3, Paint()..color = Colors.white)
      ..drawCircle(
        const Offset(19, 49),
        1.6,
        Paint()..color = const Color(0xCCFFFFFF),
      )
      ..drawPath(
        // Sad eyebrows rise towards the middle of the face.
        Path()
          ..moveTo(9, isSad ? 25 : 30)
          ..quadraticBezierTo(18, isSad ? 26 : 26, 27, isSad ? 33 : 30),
        _line(4),
      );
  }

  void _mouth(Canvas canvas) {
    final path = Path();
    if (mood == FaceMood.sad) {
      path
        ..moveTo(35, 76)
        ..quadraticBezierTo(50, 59, 65, 76);
    } else {
      path
        ..moveTo(36, 69)
        ..lineTo(64, 69);
    }
    canvas.drawPath(path, _line(5));
  }

  void _tear(Canvas canvas, Offset top, double scale) {
    const bounds = Rect.fromLTWH(-7, 0, 14, 22);
    final drop = Path()
      ..moveTo(0, 0)
      ..cubicTo(3, 6, 7, 10, 7, 15)
      ..arcToPoint(const Offset(-7, 15), radius: const Radius.circular(7))
      ..cubicTo(-7, 10, -3, 6, 0, 0);
    canvas
      ..save()
      ..translate(top.dx, top.dy)
      ..scale(scale)
      ..drawPath(
        drop,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFBDEBFF), Color(0xFF2E9BF2)],
          ).createShader(bounds),
      )
      ..drawCircle(
        const Offset(-2.5, 14),
        2,
        Paint()..color = const Color(0xE6FFFFFF),
      )
      ..restore();
  }

  Paint _line(double width) => Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_FacePainter oldDelegate) => oldDelegate.mood != mood;
}
