import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Two dice with a crown, drawn in code because there is no logo asset yet.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 0.76),
      painter: const _BrandLogoPainter(),
    ),
  );
}

class _BrandLogoPainter extends CustomPainter {
  const _BrandLogoPainter();

  // Drawn on a 100 x 76 canvas and scaled to the requested size.
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    _die(canvas, const Offset(62, 53), 17, 0.25, top: 1, left: 2, right: 3);
    _die(canvas, const Offset(33, 43), 26, -0.2, top: 2, left: 4, right: 5);
    _crown(canvas, const Offset(77, 20));
  }

  void _die(
    Canvas canvas,
    Offset center,
    double r,
    double angle, {
    required int top,
    required int left,
    required int right,
  }) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);

    // Isometric cube: each face is spanned by two edges from the near corner.
    final x = Offset(r * 0.87, -r * 0.45);
    final y = Offset(-r * 0.87, -r * 0.45);
    final z = Offset(0, r * 0.95);

    _face(canvas, y, x, top, Colors.white, r);
    _face(canvas, y, z, left, const Color(0xFFDDE1F2), r);
    _face(canvas, x, z, right, const Color(0xFFBFC6E2), r);
    canvas.restore();
  }

  void _face(
    Canvas canvas,
    Offset u,
    Offset v,
    int pips,
    Color color,
    double r,
  ) {
    final path = Path()..addPolygon([Offset.zero, u, u + v, v], true);
    canvas
      ..drawPath(path, Paint()..color = color)
      // A round-joined stroke in the same colour softens the corners.
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 0.14,
      );

    final pipPaint = Paint()..color = const Color(0xFF1B2145);
    for (final p in _pips[pips]!) {
      final c = u * p.dx + v * p.dy;
      final d = r * 0.09;
      canvas.drawPath(
        Path()..addPolygon([
          for (final q in _unitCircle) c + (u * q.dx + v * q.dy) * (d / r),
        ], true),
        pipPaint,
      );
    }
  }

  void _crown(Canvas canvas, Offset center) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(0.22);
    const bounds = Rect.fromLTRB(-16, -14, 16, 12);
    final path = Path()
      ..addPolygon(const [
        Offset(-12, 11),
        Offset(-15, -6),
        Offset(-7, 1),
        Offset(0, -11),
        Offset(7, 1),
        Offset(15, -6),
        Offset(12, 11),
      ], true);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.gold, AppColors.goldDark],
      ).createShader(bounds);

    canvas
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.gold.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(path, paint);
    for (final tip in const [Offset(-15, -7), Offset(0, -12), Offset(15, -7)]) {
      canvas.drawCircle(tip, 2.6, paint);
    }
    canvas
      ..drawLine(
        const Offset(-11, 7),
        const Offset(11, 7),
        Paint()
          ..color = const Color(0xFFFFE28A)
          ..strokeWidth = 1.6,
      )
      ..restore();
  }

  static const _pips = {
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.28, 0.28), Offset(0.72, 0.72)],
    3: [Offset(0.25, 0.25), Offset(0.5, 0.5), Offset(0.75, 0.75)],
    4: [
      Offset(0.28, 0.28),
      Offset(0.72, 0.28),
      Offset(0.28, 0.72),
      Offset(0.72, 0.72),
    ],
    5: [
      Offset(0.25, 0.25),
      Offset(0.75, 0.25),
      Offset(0.5, 0.5),
      Offset(0.25, 0.75),
      Offset(0.75, 0.75),
    ],
  };

  static final _unitCircle = [
    for (var i = 0; i < 16; i++) Offset.fromDirection(i * 3.14159265 / 8),
  ];

  @override
  bool shouldRepaint(_BrandLogoPainter oldDelegate) => false;
}
