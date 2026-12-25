import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/onboarding_item.dart';

class OnboardingBackground extends StatelessWidget {
  const OnboardingBackground({
    super.key,
    required this.type,
    required this.child,
  });

  final OnboardingType type;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      OnboardingType.welcome => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.navyBlue,
              Color(0xFF12367F),
              AppColors.skyBlue,
              AppColors.skyLight,
              Color(0xFF24508F),
              AppColors.navy,
              AppColors.navyDeep,
            ],
            stops: [0, 0.24, 0.4, 0.54, 0.68, 0.82, 1],
          ),
        ),
        child: CustomPaint(painter: const _CloudsPainter(), child: child),
      ),
      OnboardingType.multiplayer => _Glow(
        color: AppColors.purpleGlow,
        child: child,
      ),
      OnboardingType.ai => _Glow(color: AppColors.blueGlow, child: child),
    };
  }
}

/// Navy page with a soft light behind the illustration.
class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyBlue, AppColors.navy, AppColors.navyDeep],
          stops: [0, 0.6, 1],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.35),
            radius: 0.95,
            colors: [
              color,
              color.withValues(alpha: 0.45),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.5, 1],
          ),
        ),
        child: child,
      ),
    );
  }
}

class _CloudsPainter extends CustomPainter {
  const _CloudsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _cloud(canvas, Offset(size.width * 0.84, size.height * 0.37), 72);
    _cloud(canvas, Offset(size.width * 0.08, size.height * 0.45), 88);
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
  bool shouldRepaint(_CloudsPainter oldDelegate) => false;
}
