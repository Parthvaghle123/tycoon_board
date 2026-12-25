import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../game/domain/game_setup.dart';
import '../../domain/quick_play_mode.dart';
import 'setup_option.dart';

/// Asks for the number of rounds and the net worth goal. Closes with the
/// chosen [GameSetup], or with null when dismissed.
class GameSetupDialog extends StatefulWidget {
  const GameSetupDialog({super.key, required this.mode});

  final QuickPlayMode mode;

  @override
  State<GameSetupDialog> createState() => _GameSetupDialogState();
}

class _GameSetupDialogState extends State<GameSetupDialog> {
  /// The solo debug game starts far above every goal, so it has none.
  late final _hasGoal = widget.mode != QuickPlayMode.onePlayer;

  int? _rounds = roundOptions.first;
  int _goal = netWorthGoalOptions.first;

  void _start() => Navigator.pop<GameSetup>(context, (
    mode: widget.mode,
    rounds: _rounds,
    netWorthGoal: _hasGoal ? _goal : null,
  ));

  @override
  Widget build(BuildContext context) {
    return GamePopup(
      title: 'Game Setup',
      onClose: () => Navigator.pop(context),
      child: Column(
        children: [
          _ModeSummary(mode: widget.mode),
          const SizedBox(height: 16),
          _Section(
            icon: Icons.flag_rounded,
            title: 'Select Rounds',
            options: [
              for (final rounds in roundOptions)
                SetupOption(
                  value: rounds == null ? null : '$rounds',
                  label: rounds == null ? 'Unlimited' : 'Rounds',
                  isSelected: rounds == _rounds,
                  onTap: () => setState(() => _rounds = rounds),
                ),
            ],
          ),
          if (_hasGoal) ...[
            const SizedBox(height: 14),
            _Section(
              icon: Icons.emoji_events_rounded,
              title: 'Net Worth Goal',
              options: [
                for (final goal in netWorthGoalOptions)
                  SetupOption(
                    value: formatMoney(goal),
                    label: 'Goal',
                    isSelected: goal == _goal,
                    onTap: () => setState(() => _goal = goal),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Start Game',
            icon: Icons.play_arrow_rounded,
            onPressed: _start,
          ),
        ],
      ),
    );
  }
}

/// The chosen mode with one pawn for every player.
class _ModeSummary extends StatelessWidget {
  const _ModeSummary({required this.mode});

  final QuickPlayMode mode;

  @override
  Widget build(BuildContext context) {
    final isAi = mode == QuickPlayMode.ai;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        children: [
          for (var i = 0; i < mode.playerCount; i++)
            PlayerPawn(playerIndex: i, height: 46),
          if (isAi)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(
                Icons.smart_toy_rounded,
                size: 42,
                color: AppColors.gold,
              ),
            ),
          const SizedBox(width: 12),
          Text(mode.title, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.options,
  });

  final IconData icon;
  final String title;
  final List<Widget> options;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0x66090C2C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.gold, size: 24),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (index, option) in options.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: option),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
