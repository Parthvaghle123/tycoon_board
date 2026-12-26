import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/onboarding_item.dart';

/// Light rays and sparkles behind the picture, in the colour of the slide.
class OnboardingBackground extends StatelessWidget {
  const OnboardingBackground({
    super.key,
    required this.type,
    required this.child,
  });

  final OnboardingType type;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BackgroundPainter(
      colors: switch (type) {
        OnboardingType.welcome => const [
          Color(0xFF6FBBFA),
          Color(0xFF2A6FD6),
          Color(0xFF123C8C),
        ],
        OnboardingType.multiplayer => const [
          Color(0xFFA078FF),
          Color(0xFF6236D2),
          Color(0xFF2C1A7A),
        ],
        OnboardingType.ai => const [
          Color(0xFF4F8BFF),
          Color(0xFF2B4FD0),
          Color(0xFF16247A),
        ],
      },
      hasClouds: type == OnboardingType.welcome,
    ),
    child: child,
  );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter({required this.colors, required this.hasClouds});

  static const _rayCount = 14;

  // Position as a fraction of the page, then size in logical pixels.
  static const _sparkles = [
    (Offset(0.1, 0.1), 8.0),
    (Offset(0.88, 0.08), 6.0),
    (Offset(0.94, 0.26), 9.0),
    (Offset(0.06, 0.3), 6.0),
    (Offset(0.7, 0.05), 4.0),
    (Offset(0.28, 0.06), 4.0),
  ];

  /// From the light behind the picture outwards.
  final List<Color> colors;
  final bool hasClouds;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Offset.zero & size;
    final center = Offset(size.width / 2, size.height * 0.34);
    final reach = size.longestSide;
    final light = Rect.fromCircle(center: center, radius: reach * 0.62);

    canvas
      ..save()
      ..clipRect(page)
      ..drawRect(
        page,
        Paint()..shader = RadialGradient(colors: colors).createShader(light),
      );

    final ray = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.2),
          Colors.white.withValues(alpha: 0.04),
        ],
      ).createShader(light);
    const step = 2 * math.pi / _rayCount;
    for (var i = 0; i < _rayCount; i++) {
      canvas.drawPath(
        Path()..addPolygon([
          center,
          center + Offset.fromDirection((i - 0.25) * step, reach),
          center + Offset.fromDirection((i + 0.25) * step, reach),
        ], true),
        ray,
      );
    }

    if (hasClouds) {
      _cloud(canvas, Offset(size.width * 0.85, size.height * 0.2), 84);
      _cloud(canvas, Offset(size.width * 0.1, size.height * 0.25), 96);
    }

    // Darker towards the bottom, where the panel and the button are.
    canvas.drawRect(
      page,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00080D22), Color(0xE6080D22), AppColors.navyDeep],
          stops: [0.4, 0.8, 1],
        ).createShader(page),
    );

    final sparklePaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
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
    canvas.restore();
  }

  void _cloud(Canvas canvas, Offset center, double width) {
    final rect = Rect.fromCenter(
      center: center,
      width: width,
      height: width * 0.5,
    );
    Rect circle(double x, double y, double radius) => Rect.fromCircle(
      center: rect.topLeft + Offset(width * x, width * y),
      radius: width * radius,
    );

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            rect.left,
            rect.top + width * 0.28,
            rect.right,
            rect.bottom,
          ),
          Radius.circular(width * 0.11),
        ),
      )
      ..addOval(circle(0.28, 0.28, 0.16))
      ..addOval(circle(0.52, 0.2, 0.22))
      ..addOval(circle(0.76, 0.32, 0.14));

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.75),
            Colors.white.withValues(alpha: 0.2),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.hasClouds != hasClouds;
}
