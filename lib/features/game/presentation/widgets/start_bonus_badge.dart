import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../domain/game_state.dart';

/// Pops up over the board when a player gets the START bonus.
class StartBonusBadge extends StatelessWidget {
  const StartBonusBadge({super.key, required this.playerName});

  final String playerName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const ink = Color(0xFF5A2A08);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE98F), Color(0xFFFFB52B)],
          ),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, 6)),
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.3, -0.4),
                  colors: [Color(0xFFFFF3B0), Color(0xFFF0A01A)],
                ),
                border: Border.all(color: const Color(0xFFB8690C), width: 3),
              ),
              child: const Icon(
                Icons.attach_money_rounded,
                size: 34,
                color: Color(0xFF9A5206),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '+${formatMoney(GamePlayer.startBonus)}',
                  style: textTheme.headlineMedium?.copyWith(
                    color: ink,
                    height: 1.1,
                  ),
                ),
                Text(
                  '$playerName • Start bonus',
                  style: textTheme.titleSmall?.copyWith(
                    color: ink,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
