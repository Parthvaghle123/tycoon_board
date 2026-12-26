import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_back_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/raised_frame.dart';
import '../../domain/game_state.dart';

/// Leave button with the round counter and the net worth goal.
class GameHeader extends StatelessWidget {
  const GameHeader({super.key, required this.game, required this.onLeave});

  final GameState game;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final rounds = game.setup.rounds;
    final goal = game.setup.netWorthGoal;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 5),
      child: Row(
        children: [
          GameBackButton(tooltip: 'Leave game', onPressed: onLeave),
          const SizedBox(width: 10),
          Expanded(
            child: _InfoPill(
              icon: Icons.flag_rounded,
              colors: const [Color(0xFFFF8A6B), Color(0xFFD9303B)],
              label: 'Round',
              value: '${game.round} / ${rounds ?? '∞'}',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _InfoPill(
              icon: Icons.emoji_events_rounded,
              colors: const [Color(0xFFFFD75E), Color(0xFFEE8F12)],
              label: 'Goal',
              value: goal == null ? 'None' : formatMoney(goal),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.colors,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final List<Color> colors;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final shadows = [
      Shadow(
        color: PrimaryButtonStyle.blue.outline,
        offset: const Offset(0, 1.5),
      ),
    ];

    // As high as the back button beside it.
    return SizedBox(
      height: GameBackButton.size + GameBackButton.depth,
      child: RaisedFrame(
        radius: GameBackButton.radius,
        rimWidth: GameBackButton.rimWidth,
        edge: GameBackButton.edge,
        shadow: GameBackButton.shadow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: colors,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          height: 1.1,
                          color: AppColors.textPrimary,
                          shadows: shadows,
                        ),
                      ),
                      Text(
                        value,
                        style: textTheme.titleMedium?.copyWith(
                          height: 1.15,
                          color: AppColors.textPrimary,
                          shadows: shadows,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
