import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/face_emoji.dart';
import '../../domain/game_state.dart';

/// Picture at the top of the result: the trophy, or a face when nobody at
/// this phone has won. It pops in over a burst of light.
class ResultHero extends StatelessWidget {
  const ResultHero({super.key, required this.result});

  static const _height = 168.0;

  final GameResult result;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _height,
      child: CustomPaint(
        painter: _BurstPainter(result),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.3, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: switch (result) {
              GameResult.win => Image.asset(
                AppAssets.trophy,
                height: 150,
                semanticLabel: 'Trophy',
              ),
              GameResult.lose => const FaceEmoji(mood: FaceMood.sad, size: 124),
              GameResult.draw => const FaceEmoji(
                mood: FaceMood.neutral,
                size: 124,
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// Glow and light rays, with confetti for a win.
class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.result);

  static const _rayCount = 14;
  static const _confettiColors = [
    Color(0xFFFF6B6B),
    Color(0xFFFFD84D),
    Color(0xFF5CD6FF),
    Color(0xFF6BE584),
    Color(0xFFFF9BE2),
  ];

  final GameResult result;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.height * 0.62;
    final color = switch (result) {
      GameResult.win => const Color(0xFFFFD75E),
      GameResult.lose => const Color(0xFF6FA8FF),
      GameResult.draw => const Color(0xFFB79CFF),
    };
    final bounds = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
        ).createShader(bounds),
    );

    final rays = Path();
    const step = 2 * math.pi / _rayCount;
    for (var i = 0; i < _rayCount; i++) {
      rays.addPolygon([
        center,
        center + Offset.fromDirection((i - 0.22) * step, radius),
        center + Offset.fromDirection((i + 0.22) * step, radius),
      ], true);
    }
    canvas.drawPath(
      rays,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.4), color.withValues(alpha: 0)],
        ).createShader(bounds),
    );

    if (result == GameResult.win) _confetti(canvas, size);
  }

  void _confetti(Canvas canvas, Size size) {
    // A fixed seed keeps the pieces in place between repaints.
    final random = math.Random(7);
    for (var i = 0; i < 34; i++) {
      // Keeps to the sides, clear of the trophy.
      final fromSide = random.nextDouble() * size.width * 0.27;
      canvas
        ..save()
        ..translate(
          i.isEven ? fromSide : size.width - fromSide,
          random.nextDouble() * size.height,
        )
        ..rotate(random.nextDouble() * math.pi)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 5 + random.nextDouble() * 4,
              height: 4,
            ),
            const Radius.circular(1.5),
          ),
          Paint()..color = _confettiColors[i % _confettiColors.length],
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.result != result;
}
