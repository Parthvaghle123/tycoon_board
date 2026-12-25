import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/game_setup.dart';
import '../../domain/game_state.dart';
import '../providers/game_providers.dart';

/// Green at first, then orange, and red for the last ten seconds.
Color clockColor(int secondsLeft) => switch (secondsLeft) {
  > 20 => const Color(0xFF27A84A),
  > 10 => const Color(0xFFF08A12),
  _ => const Color(0xFFE0323C),
};

/// Round countdown for the corner of a popup.
class TurnClock extends ConsumerWidget {
  const TurnClock({super.key, required this.setup});

  static const _size = 54.0;

  final GameSetup setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secondsLeft = ref.watch(
      gameControllerProvider(setup).select((game) => game.secondsLeft),
    );

    return Semantics(
      label: '$secondsLeft seconds left',
      excludeSemantics: true,
      child: Container(
        width: _size,
        height: _size,
        padding: const EdgeInsets.all(5),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0xFF8E98BD), offset: Offset(0, 4)),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: secondsLeft / GameState.turnSeconds,
              strokeWidth: 5,
              strokeCap: StrokeCap.round,
              color: clockColor(secondsLeft),
              backgroundColor: const Color(0xFFDDE2F0),
            ),
            Center(
              child: Text(
                '$secondsLeft',
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(height: 1.1, color: const Color(0xFF1B2145)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small pill on the edge of a player's card.
class PanelBadge extends StatelessWidget {
  const PanelBadge({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    required this.semanticLabel,
  });

  final IconData icon;
  final String text;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 3),
          Text(
            text,
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontSize: 13, height: 1.1),
          ),
        ],
      ),
    ),
  );
}
