import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/game_card.dart';
import 'play_badge.dart';

/// Share of the card's width used by the picture, in percent.
const _pictureFlex = 38;

/// Full-width tile with a [picture] on a bright panel and the [details] on a
/// dark one, split by a slanted line.
class SplitCard extends StatelessWidget {
  const SplitCard({
    super.key,
    required this.style,
    required this.height,
    required this.onTap,
    required this.picture,
    required this.details,
  });

  final GameCardStyle style;
  final double height;
  final VoidCallback onTap;
  final Widget picture;
  final Widget details;

  @override
  Widget build(BuildContext context) => GameCard(
    style: style,
    height: height,
    rayOrigin: const Alignment(-0.62, 0),
    onTap: onTap,
    child: CustomPaint(
      painter: _DarkPanelPainter(style),
      child: Row(
        children: [
          Expanded(
            flex: _pictureFlex,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 5, 6, 3),
              child: picture,
            ),
          ),
          Expanded(
            flex: 100 - _pictureFlex,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 12, 4),
              child: Row(
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 8),
                  const PlayBadge(),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DarkPanelPainter extends CustomPainter {
  const _DarkPanelPainter(this.style);

  final GameCardStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final split = size.width * _pictureFlex / 100;
    final top = Offset(split + 14, 0);
    final bottom = Offset(split - 10, size.height);
    final panel = Path()
      ..addPolygon([
        top,
        Offset(size.width, 0),
        Offset(size.width, size.height),
        bottom,
      ], true);

    canvas
      ..drawPath(
        panel,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(style.edge, AppColors.navy, 0.2)!,
              Color.lerp(style.edge, AppColors.navy, 0.65)!,
            ],
          ).createShader(Offset.zero & size),
      )
      ..drawLine(
        top,
        bottom,
        Paint()
          ..color = style.rim
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_DarkPanelPainter oldDelegate) =>
      oldDelegate.style != style;
}
