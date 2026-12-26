import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/face_emoji.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/game_state.dart';
import 'result_hero.dart';

/// Closes with true when the player wants to leave the running game.
class LeaveGameDialog extends StatelessWidget {
  const LeaveGameDialog({super.key});

  @override
  Widget build(BuildContext context) => GamePopup(
    title: 'Leave game?',
    child: Column(
      children: [
        Text(
          'This game will be lost.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Keep Playing',
          onPressed: () => Navigator.pop(context, false),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'Leave',
          icon: Icons.logout_rounded,
          style: PrimaryButtonStyle.red,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
}

/// Final standings. Closes with true to play again, false to leave. An online
/// game cannot be played again.
class GameOverDialog extends StatelessWidget {
  const GameOverDialog({super.key, required this.game});

  final GameState game;

  String get _title => switch (game.result) {
    GameResult.draw => "It's a draw!",
    GameResult.lose => 'You lose!',
    GameResult.win when game.leaders.single.name == 'You' => 'You win!',
    GameResult.win => '${game.leaders.single.name} wins!',
  };

  /// Why the game has ended before its last round.
  String? get _reason {
    if (game.isDeserted) return 'Everyone else has left the game';
    if (game.bankruptPlayer case final player?) {
      return player.name == 'You'
          ? 'Your cash fell to ${formatMoney(player.cash)}'
          : "${player.name}'s cash fell to ${formatMoney(player.cash)}";
    }
    return game.isGoalReached
        ? 'Reached the ${formatMoney(game.setup.netWorthGoal!)} goal'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final standings = game.players.indexed.toList()
      ..sort((a, b) => b.$2.netWorth.compareTo(a.$2.netWorth));

    return PopScope(
      canPop: false,
      child: GamePopup(
        title: 'Game Over',
        child: Column(
          children: [
            ResultHero(result: game.result),
            const SizedBox(height: 4),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
            if (_reason case final reason?)
              Text(
                reason,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            const SizedBox(height: 12),
            for (final (index, player) in standings)
              _StandingRow(
                player: player,
                playerIndex: index,
                // Nobody has won or lost a draw.
                hasWon: game.result == GameResult.draw
                    ? null
                    : game.leaders.contains(player),
              ),
            const SizedBox(height: 10),
            if (game.setup.match == null) ...[
              PrimaryButton(
                label: 'Play Again',
                icon: Icons.replay_rounded,
                onPressed: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 10),
            ],
            PrimaryButton(
              label: 'Exit',
              icon: Icons.logout_rounded,
              style: PrimaryButtonStyle.red,
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.player,
    required this.playerIndex,
    required this.hasWon,
  });

  final GamePlayer player;
  final int playerIndex;
  final bool? hasWon;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    final isWinner = hasWon ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isWinner ? const Color(0x47FFC42E) : const Color(0x66090C2C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isWinner ? AppColors.buttonRim : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          PlayerPawn(playerIndex: playerIndex, height: 38),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(player.name, style: style?.copyWith(height: 1.15)),
                  if (hasWon != null)
                    Text(
                      isWinner ? 'Winner' : 'Lost',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.15,
                        color: isWinner
                            ? AppColors.buttonRim
                            : const Color(0xFFFF8F85),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                formatMoney(player.netWorth),
                style: style?.copyWith(color: AppColors.buttonRim),
              ),
            ),
          ),
          if (hasWon != null) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 32,
              child: Center(
                child: isWinner
                    ? Image.asset(AppAssets.trophy, height: 32)
                    : const FaceEmoji(mood: FaceMood.sad, size: 28),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
