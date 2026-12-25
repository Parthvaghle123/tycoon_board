import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Night sky with a purple light behind the board and a few sparkles.
class LoginBackground extends StatelessWidget {
  const LoginBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: const _LoginBackgroundPainter(), child: child);
}

class _LoginBackgroundPainter extends CustomPainter {
  const _LoginBackgroundPainter();

  // Position as a fraction of the page, then size in logical pixels.
  static const _sparkles = [
    (Offset(0.12, 0.09), 7.0),
    (Offset(0.88, 0.07), 5.0),
    (Offset(0.93, 0.21), 8.0),
    (Offset(0.07, 0.26), 5.0),
    (Offset(0.8, 0.29), 4.0),
    (Offset(0.2, 0.34), 4.0),
    (Offset(0.95, 0.4), 4.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final page = Offset.zero & size;
    canvas.drawRect(
      page,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.navyBlue,
            Color(0xFF2B2A7A),
            AppColors.navy,
            AppColors.navyDeep,
          ],
          stops: [0, 0.36, 0.64, 1],
        ).createShader(page),
    );

    final glow = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.38),
      width: size.width * 1.3,
      height: size.height * 0.56,
    );
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.purpleLight.withValues(alpha: 0.75),
            AppColors.purpleGlow.withValues(alpha: 0.35),
            AppColors.purpleGlow.withValues(alpha: 0),
          ],
          radius: 0.5,
          stops: const [0, 0.5, 1],
          transform: _FitCircleToOval(glow),
        ).createShader(glow),
    );

    final sparklePaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (final (position, r) in _sparkles) {
      final c = Offset(position.dx * size.width, position.dy * size.height);
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r),
        sparklePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_LoginBackgroundPainter oldDelegate) => false;
}

/// RadialGradient sizes itself to the shorter side; stretch it to the oval.
class _FitCircleToOval extends GradientTransform {
  const _FitCircleToOval(this.oval);

  final Rect oval;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final scaleX = oval.width / oval.shortestSide;
    final scaleY = oval.height / oval.shortestSide;
    return Matrix4.identity()
      ..translateByDouble(oval.center.dx, oval.center.dy, 0, 1)
      ..scaleByDouble(scaleX, scaleY, 1, 1)
      ..translateByDouble(-oval.center.dx, -oval.center.dy, 0, 1);
  }
}
