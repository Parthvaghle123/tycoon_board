import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/game_state.dart';
import 'turn_clock.dart';

/// How a [PlayerPanel] uses its space.
enum PlayerPanelLayout {
  /// One short line, for small screens.
  compact(66),

  /// Pawn beside the text, for two players.
  wide(104),

  /// Pawn above the text, for three or four players.
  tall(142);

  const PlayerPanelLayout(this.height);

  final double height;
}

/// A player's pawn, name, cash, total value and progress towards the goal. Lit
/// up while it is their turn.
class PlayerPanel extends StatelessWidget {
  const PlayerPanel({
    super.key,
    required this.player,
    required this.playerIndex,
    required this.goal,
    required this.isCurrent,
    required this.layout,
    required this.secondsLeft,
  });

  static const _edge = 5.0;

  final GamePlayer player;
  final int playerIndex;

  /// Net worth to reach, or null when the game has no goal.
  final int? goal;
  final bool isCurrent;
  final PlayerPanelLayout layout;

  /// Time this player has for their turn.
  final int secondsLeft;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isCurrent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _buildCard(context),
          Positioned(
            top: -10,
            right: 10,
            child: player.isJailed
                ? PanelBadge(
                    icon: Icons.lock_rounded,
                    text: '${player.jailTurns}',
                    color: const Color(0xFF39415F),
                    semanticLabel: 'In jail, ${player.jailTurns} turns left',
                  )
                : PanelBadge(
                    icon: Icons.timer_rounded,
                    text: '${secondsLeft}s',
                    color: isCurrent
                        ? clockColor(secondsLeft)
                        : const Color(0xFF39415F),
                    semanticLabel: '$secondsLeft seconds left',
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final (light, dark) = playerColors[playerIndex];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: layout.height - _edge,
      margin: const EdgeInsets.only(bottom: _edge),
      padding: EdgeInsets.all(layout == PlayerPanelLayout.compact ? 4 : 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isCurrent
              ? [
                  Color.lerp(dark, light, 0.25)!,
                  Color.lerp(dark, AppColors.navy, 0.35)!,
                ]
              : [
                  Color.lerp(AppColors.surface, dark, 0.3)!,
                  Color.lerp(AppColors.surface, dark, 0.1)!,
                ],
        ),
        border: Border.all(
          color: isCurrent
              ? AppColors.buttonRim
              : Color.lerp(AppColors.divider, light, 0.3)!,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: light.withValues(alpha: isCurrent ? 0.5 : 0),
            blurRadius: 18,
          ),
          BoxShadow(
            color: isCurrent
                ? AppColors.buttonEdge
                : Color.lerp(AppColors.navyDeep, dark, 0.3)!,
            offset: const Offset(0, _edge),
          ),
        ],
      ),
      child: switch (layout) {
        PlayerPanelLayout.compact => FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              PlayerPawn(playerIndex: playerIndex, height: 42),
              const SizedBox(width: 6),
              _buildText(context, CrossAxisAlignment.start),
            ],
          ),
        ),
        PlayerPanelLayout.wide => Row(
          children: [
            _buildAvatar(62),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _buildText(
                        context,
                        CrossAxisAlignment.start,
                        scale: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildProgress(),
                ],
              ),
            ),
          ],
        ),
        PlayerPanelLayout.tall => Column(
          children: [
            _buildAvatar(56),
            const SizedBox(height: 4),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _buildText(context, CrossAxisAlignment.center),
              ),
            ),
            const SizedBox(height: 4),
            _buildProgress(),
          ],
        ),
      },
    );
  }

  Widget _buildText(
    BuildContext context,
    CrossAxisAlignment alignment, {
    double scale = 1,
  }) {
    final style = Theme.of(context).textTheme.titleSmall;
    final cash = Text(
      formatMoney(player.cash),
      semanticsLabel: 'Cash ${formatMoney(player.cash)}',
      style: style?.copyWith(
        fontSize: 17 * scale,
        height: 1.2,
        color: player.cash < 0 ? const Color(0xFFFFB3AB) : AppColors.buttonRim,
      ),
    );
    final total = Text(
      '/ ${formatMoney(player.netWorth)}',
      semanticsLabel: 'Total value ${formatMoney(player.netWorth)}',
      style: style?.copyWith(fontSize: 14 * scale, height: 1.2),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          player.name,
          style: style?.copyWith(fontSize: 15 * scale, height: 1.2),
        ),
        // Only two players leave enough width for both on one line.
        if (layout == PlayerPanelLayout.wide)
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [cash, const SizedBox(width: 4), total],
          )
        else ...[
          cash,
          total,
        ],
      ],
    );
  }

  Widget _buildAvatar(double size) {
    final (light, dark) = playerColors[playerIndex];
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            margin: const EdgeInsets.all(3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Colors.white, Color.lerp(Colors.white, light, 0.55)!],
              ),
            ),
            child: PlayerPawn(playerIndex: playerIndex, height: size * 0.72),
          ),
          // Empties as the player's time runs out.
          CircularProgressIndicator(
            value: isCurrent ? secondsLeft / GameState.turnSeconds : 1,
            strokeWidth: 4.5,
            strokeCap: StrokeCap.round,
            color: isCurrent ? clockColor(secondsLeft) : dark,
            backgroundColor: const Color(0x73060A20),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    final goal = this.goal;
    if (goal == null) return const SizedBox.shrink();
    return Semantics(
      label: 'Progress to goal',
      child: LinearProgressIndicator(
        value: (player.netWorth / goal).clamp(0.0, 1.0),
        minHeight: 8,
        borderRadius: BorderRadius.circular(8),
        color: AppColors.gold,
        backgroundColor: const Color(0x73060A20),
      ),
    );
  }
}
