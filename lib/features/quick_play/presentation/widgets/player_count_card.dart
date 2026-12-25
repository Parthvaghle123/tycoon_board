import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/game_card.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/quick_play_mode.dart';
import 'pawns_illustration.dart';
import 'play_badge.dart';

/// Share of the card's width used by the pawns, in percent.
const _pictureFlex = 38;

/// Full-width tile for a game with 1 to 4 players: pawns on a bright panel
/// and the details on a dark one, split by a slanted line.
class PlayerCountCard extends StatelessWidget {
  const PlayerCountCard({
    super.key,
    required this.mode,
    required this.height,
    required this.onTap,
  });

  final QuickPlayMode mode;
  final double height;
  final VoidCallback onTap;

  GameCardStyle get _style => switch (mode.playerCount) {
    1 => GameCardStyle.purple,
    2 => GameCardStyle.blue,
    3 => GameCardStyle.orange,
    _ => GameCardStyle.green,
  };

  @override
  Widget build(BuildContext context) {
    return GameCard(
      style: _style,
      height: height,
      rayOrigin: const Alignment(-0.62, 0),
      onTap: onTap,
      child: CustomPaint(
        painter: _DarkPanelPainter(_style),
        child: Row(
          children: [
            Expanded(
              flex: _pictureFlex,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 6, 3),
                child: PawnsIllustration(count: mode.playerCount),
              ),
            ),
            Expanded(
              flex: 100 - _pictureFlex,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 12, 4),
                child: Row(
                  children: [
                    Expanded(child: _buildDetails(context)),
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

  Widget _buildDetails(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mode.title,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: 26,
              height: 1.1,
            ),
          ),
          Text(
            mode.description,
            style: textTheme.bodyMedium?.copyWith(color: _style.rim),
          ),
          const SizedBox(height: 5),
          _Seats(taken: mode.playerCount),
        ],
      ),
    );
  }
}

/// The four seats of a game, coloured where a player sits.
class _Seats extends StatelessWidget {
  const _Seats({required this.taken});

  final int taken;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, (light, dark)) in playerColors.indexed)
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: index < taken ? dark : Colors.transparent,
              border: Border.all(
                color: index < taken ? light : Colors.white30,
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.person_rounded,
              size: 14,
              color: index < taken ? Colors.white : Colors.white30,
            ),
          ),
      ],
    );
  }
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
