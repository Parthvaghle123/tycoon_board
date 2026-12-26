import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/room.dart';

/// One seat of the lobby in its player's colour, dark while it is [player]less.
class LobbySeat extends StatelessWidget {
  const LobbySeat({
    super.key,
    required this.seat,
    required this.player,
    required this.isHost,
    required this.isViewer,
  });

  final int seat;
  final RoomPlayer? player;
  final bool isHost;

  /// Whether the player holds this phone.
  final bool isViewer;

  @override
  Widget build(BuildContext context) {
    final (light, dark) = playerColors[seat];
    final player = this.player;
    final isReady = player?.isReady ?? false;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 68,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: player == null
              ? const [Color(0xFF1B2050), Color(0xFF14183F)]
              : [Color.lerp(light, dark, 0.55)!, dark],
        ),
        border: Border.all(
          color: isReady
              ? AppColors.buttonRim
              : player == null
              ? const Color(0xFF4A5390)
              : light,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: isReady
                ? AppColors.buttonEdge
                : player == null
                ? const Color(0xFF0B0E2B)
                : Color.lerp(dark, Colors.black, 0.5)!,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: player == null ? const Color(0x33FFFFFF) : Colors.white,
            ),
            child: player == null
                ? const Icon(
                    Icons.person_add_rounded,
                    color: Colors.white54,
                    size: 26,
                  )
                : PlayerPawn(playerIndex: seat, height: 40),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player?.name ?? 'Waiting for a friend…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    height: 1.15,
                    color: player == null ? Colors.white60 : Colors.white,
                    shadows: player == null
                        ? null
                        : const [
                            Shadow(
                              color: Color(0x80000000),
                              offset: Offset(0, 1.5),
                            ),
                          ],
                  ),
                ),
                if (isHost || isViewer)
                  Text(
                    [if (isHost) 'Host', if (isViewer) 'You'].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
          if (player != null) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: _buildStatus(textTheme, isReady),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatus(TextTheme textTheme, bool isReady) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: isReady ? const Color(0xFF27A84A) : const Color(0x8C060A20),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: isReady ? Colors.white : Colors.white24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isReady ? Icons.check_rounded : Icons.hourglass_top_rounded,
          size: 16,
          color: Colors.white,
        ),
        const SizedBox(width: 4),
        Text(
          isReady ? 'Ready' : 'Not ready',
          style: textTheme.titleSmall?.copyWith(fontSize: 13, height: 1.15),
        ),
      ],
    ),
  );
}
