import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.divider),
            ),
            child: IconButton(
              tooltip: 'Leave game',
              onPressed: onLeave,
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InfoPill(
              icon: Icons.flag_rounded,
              colors: const [Color(0xFF63B4FF), Color(0xFF1F5FD0)],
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

    return Container(
      height: 48,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 23),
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
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: textTheme.titleMedium?.copyWith(height: 1.15),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
