import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Drawn in code because there is no image asset for it yet.
class CrownIcon extends StatelessWidget {
  const CrownIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _CrownPainter());
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16);
    final paint = Paint()..color = AppColors.goldDark;
    canvas
      ..drawPath(
        Path()..addPolygon(const [
          Offset(3, 13),
          Offset(1.5, 5.5),
          Offset(5, 8),
          Offset(8, 3),
          Offset(11, 8),
          Offset(14.5, 5.5),
          Offset(13, 13),
        ], true),
        paint,
      )
      ..drawCircle(const Offset(1.5, 5), 1.3, paint)
      ..drawCircle(const Offset(8, 2.6), 1.4, paint)
      ..drawCircle(const Offset(14.5, 5), 1.3, paint);
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => false;
}
