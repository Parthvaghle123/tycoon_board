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
  wide(112),

  /// Pawn above the text, for three or four players.
  tall(142);

  const PlayerPanelLayout(this.height);

  final double height;
}

/// A player's card: their name and time on a strip in their colour, and below it
/// their pawn, cash, total value and progress towards the goal. Lit up while it
/// is their turn.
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
  static const _rim = 2.5;

  final GamePlayer player;
  final int playerIndex;

  /// Net worth to reach, or null when the game has no goal.
  final int? goal;
  final bool isCurrent;
  final PlayerPanelLayout layout;

  /// Time this player has for their turn.
  final int secondsLeft;

  bool get _isCompact => layout == PlayerPanelLayout.compact;
  bool get _isWide => layout == PlayerPanelLayout.wide;

  @override
  Widget build(BuildContext context) {
    final (light, dark) = playerColors[playerIndex];
    final radius = _isCompact ? 14.0 : 20.0;

    return Semantics(
      selected: isCurrent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: layout.height - _edge,
        margin: const EdgeInsets.only(bottom: _edge),
        padding: const EdgeInsets.all(_rim),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: isCurrent
              ? AppColors.buttonRim
              : Color.lerp(AppColors.divider, dark, 0.35),
          boxShadow: [
            BoxShadow(
              color: light.withValues(alpha: isCurrent ? 0.6 : 0),
              blurRadius: 18,
            ),
            BoxShadow(
              color: isCurrent
                  ? AppColors.buttonEdge
                  : Color.lerp(AppColors.navyDeep, dark, 0.25)!,
              offset: const Offset(0, _edge),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius - _rim),
          child: DecoratedBox(
            // Dark for every player, so that the amounts are easy to read.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(AppColors.surface, dark, isCurrent ? 0.22 : 0.08)!,
                  AppColors.navy,
                ],
              ),
            ),
            child: Column(
              children: [
                _buildHeader(context, light, dark),
                Expanded(
                  child: Padding(
                    padding: _isCompact
                        ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
                        : const EdgeInsets.fromLTRB(8, 6, 8, 8),
                    child: _buildBody(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color light, Color dark) {
    final style = Theme.of(context).textTheme.titleSmall;
    // Dimmed while others play.
    Color tone(Color color) =>
        isCurrent ? color : Color.lerp(color, AppColors.navy, 0.45)!;

    return Container(
      height: _isWide ? 30 : (_isCompact ? 19 : 25),
      padding: EdgeInsets.symmetric(horizontal: _isWide ? 9 : 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tone(Color.lerp(light, dark, 0.45)!), tone(dark)],
        ),
        border: const Border(
          bottom: BorderSide(color: Color(0x40000000), width: 1.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                player.name,
                style: style?.copyWith(
                  fontSize: _isWide ? 17 : 13,
                  height: 1.1,
                  color: Colors.white,
                  shadows: const [
                    Shadow(color: Color(0x99000000), offset: Offset(0, 1.5)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          _buildPill(style),
        ],
      ),
    );
  }

  /// The time for the turn, or how many turns are left in jail.
  Widget _buildPill(TextStyle? style) {
    final isJailed = player.isJailed;
    final size = _isWide ? 14.0 : 11.0;

    return Semantics(
      label: isJailed
          ? 'In jail, ${player.jailTurns} turns left'
          : '$secondsLeft seconds left',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _isWide ? 7 : 4,
          vertical: _isWide ? 2 : 1,
        ),
        decoration: BoxDecoration(
          color: isCurrent && !isJailed
              ? clockColor(secondsLeft)
              : const Color(0x8C060A20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isCurrent ? Colors.white : const Color(0x40FFFFFF),
            width: isCurrent ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isJailed || _isWide) ...[
              Icon(
                isJailed ? Icons.lock_rounded : Icons.timer_rounded,
                size: size,
                color: Colors.white,
              ),
              const SizedBox(width: 3),
            ],
            Text(
              isJailed ? '${player.jailTurns}' : '${secondsLeft}s',
              textScaler: TextScaler.noScaling,
              style: style?.copyWith(
                fontSize: size,
                height: 1.2,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) => switch (layout) {
    PlayerPanelLayout.compact => Row(
      children: [
        PlayerPawn(playerIndex: playerIndex, height: 30),
        const SizedBox(width: 3),
        Expanded(child: _fit(_buildAmounts(context))),
      ],
    ),
    PlayerPanelLayout.wide => Row(
      children: [
        _buildAvatar(56),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: _fit(_buildAmounts(context))),
              if (goal != null) const SizedBox(height: 5),
              _buildProgress(),
            ],
          ),
        ),
      ],
    ),
    PlayerPanelLayout.tall => Column(
      children: [
        _buildAvatar(44),
        const SizedBox(height: 2),
        Expanded(child: _fit(_buildAmounts(context), Alignment.center)),
        if (goal != null) const SizedBox(height: 3),
        _buildProgress(),
      ],
    ),
  };

  Widget _fit(Widget child, [Alignment alignment = Alignment.centerLeft]) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);

  /// Cash, and below it the total value.
  Widget _buildAmounts(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: layout == PlayerPanelLayout.tall
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          formatMoney(player.cash),
          semanticsLabel: 'Cash ${formatMoney(player.cash)}',
          style: style?.copyWith(
            fontSize: _isWide ? 23 : 18,
            height: 1.1,
            color: player.cash < 0
                ? const Color(0xFFFF9A90)
                : AppColors.buttonRim,
          ),
        ),
        Text(
          '/ ${formatMoney(player.netWorth)}',
          semanticsLabel: 'Total value ${formatMoney(player.netWorth)}',
          style: style?.copyWith(
            fontSize: _isWide ? 15 : 13,
            height: 1.15,
            color: Colors.white,
          ),
        ),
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
            strokeWidth: 4,
            strokeCap: StrokeCap.round,
            color: isCurrent ? clockColor(secondsLeft) : dark,
            backgroundColor: const Color(0x73060A20),
          ),
        ],
      ),
    );
  }

  /// A gold bar that fills up towards the trophy.
  Widget _buildProgress() {
    final goal = this.goal;
    if (goal == null) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: 'Progress to goal',
            child: LinearProgressIndicator(
              value: (player.netWorth / goal).clamp(0.0, 1.0),
              minHeight: _isWide ? 9 : 7,
              borderRadius: BorderRadius.circular(9),
              color: AppColors.gold,
              backgroundColor: const Color(0x40FFFFFF),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.emoji_events_rounded,
          size: _isWide ? 16 : 13,
          color: AppColors.gold,
        ),
      ],
    );
  }
}
