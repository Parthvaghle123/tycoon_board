import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/quick_play_mode.dart';
import 'pawns_illustration.dart';
import 'split_card.dart';

/// Full-width tile for a game with 1 to 4 players.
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
    return SplitCard(
      style: _style,
      height: height,
      onTap: onTap,
      picture: PawnsIllustration(count: mode.playerCount),
      details: _buildDetails(context),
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
