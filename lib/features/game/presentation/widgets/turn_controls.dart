import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'die_view.dart';

/// Bottom panel: the die, what is happening, and the roll button.
class TurnControls extends StatelessWidget {
  const TurnControls({
    super.key,
    required this.game,
    required this.onRoll,
    required this.isRoomy,
  });

  static const _edge = 6.0;

  final GameState game;
  final VoidCallback onRoll;

  /// Whether there is height to spare for a larger die and spacing.
  final bool isRoomy;

  /// Whose turn it is, and what they are doing.
  (String, String) get _status {
    final player = game.currentPlayer;
    return switch (game.phase) {
      TurnPhase.ready => (
        player.name == 'You' ? 'Your turn' : "${player.name}'s turn",
        _eventText ??
            switch (null) {
              _ when game.canRollHere => 'Roll the dice',
              _ when game.left.contains(game.currentIndex) =>
                'Has left the game',
              _ when player.isAi => 'Getting ready…',
              _ => 'Waiting for their roll',
            },
      ),
      TurnPhase.rolling => (player.name, 'Rolling…'),
      TurnPhase.moving => (
        player.name,
        switch (game.event) {
          StartBonusPaid() || ChanceMove() => _eventText!,
          _ => 'Rolled ${game.die}',
        },
      ),
      TurnPhase.deciding ||
      TurnPhase.chance ||
      TurnPhase.auction => (player.name, 'Landed on ${player.tile.name}'),
      TurnPhase.landed => (
        player.name,
        _eventText ?? 'Landed on ${player.tile.name}',
      ),
      TurnPhase.jailed => (
        player.name,
        player.jailTurns == 1
            ? 'In jail, last turn'
            : 'In jail, ${player.jailTurns} turns left',
      ),
      TurnPhase.finished => ('Game over', 'Thanks for playing'),
    };
  }

  String? get _eventText => switch (game.event) {
    null => null,
    StartBonusPaid() => 'Got ${formatMoney(GamePlayer.startBonus)} from Start',
    CityBought(:final sellerIndex?) =>
      'Bought ${game.currentPlayer.tile.name} '
          'from ${game.players[sellerIndex].name}',
    CityBought() => 'Bought ${game.currentPlayer.tile.name}',
    ChanceCash(:final change) =>
      change < 0
          ? 'Chance: lost ${formatMoney(-change)}'
          : 'Chance: won ${formatMoney(change)}',
    ChanceMove() => 'Chance: go to ${game.currentPlayer.tile.name}',
    AuctionCancelled() => 'Auction cancelled',
    BoxesTraded(:final partnerIndex) =>
      'Traded with ${game.players[partnerIndex].name}',
    CityUpgraded(:final tileIndex) => 'Upgraded ${boardTiles[tileIndex].name}',
    CityTooExpensive() => 'Not enough cash for ${game.currentPlayer.tile.name}',
    RollAgain() => 'Rolled a ${GameState.bonusRoll}! Roll again',
    JailFinePaid() => 'Paid ${formatMoney(GamePlayer.jailFine)} to stay free',
    TimeRanOut() => "Time's up!",
    SentToJail() => 'Goes to jail for ${GamePlayer.jailSentence} turns',
    RentPaid(:final amount, :final ownerIndex) =>
      'Paid ${formatMoney(amount)} rent to ${game.players[ownerIndex].name}',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: _edge),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.buttonRim,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, _edge)),
        ],
      ),
      child: Container(
        padding: EdgeInsets.all(isRoomy ? 12 : 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: const RadialGradient(
            center: Alignment(-0.7, -0.4),
            radius: 2.2,
            colors: [Color(0xFF5540C4), Color(0xFF1B1D57)],
          ),
        ),
        child: Row(
          children: [
            _buildDieTray(),
            SizedBox(width: isRoomy ? 14 : 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildStatus(context),
                  SizedBox(height: isRoomy ? 10 : 8),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: game.canRollHere ? 1 : 0.45,
                    child: PrimaryButton(
                      label: 'Roll',
                      icon: Icons.casino_rounded,
                      onPressed: game.canRollHere ? onRoll : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDieTray() {
    final size = isRoomy ? 125.0 : 102.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const RadialGradient(
          radius: 0.75,
          colors: [Color(0xFF25B881), Color(0xFF07573C)],
        ),
        border: Border.all(color: AppColors.buttonRim, width: 3),
        // Glows while the player may roll.
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(
              alpha: game.canRollHere ? 0.55 : 0,
            ),
            blurRadius: 16,
          ),
        ],
      ),
      child: DieView(
        value: game.die,
        isRolling: game.phase == TurnPhase.rolling,
        size: size * 0.6,
      ),
    );
  }

  Widget _buildStatus(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (title, detail) = _status;

    return Container(
      height: isRoomy ? 50 : 42,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x80090C2C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Row(
        children: [
          if (isRoomy) ...[
            PlayerPawn(playerIndex: game.currentIndex, height: 36),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(title, textTheme.titleMedium),
                  _line(
                    detail,
                    textTheme.titleSmall?.copyWith(color: AppColors.buttonRim),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(String text, TextStyle? style) => Flexible(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, style: style?.copyWith(height: 1.2)),
    ),
  );
}
