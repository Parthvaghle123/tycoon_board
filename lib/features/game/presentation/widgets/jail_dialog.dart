import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/game_state.dart';
import 'offer_widgets.dart';
import 'popup_hero.dart';

/// Asks the current player to pay the fine or go to jail. Closes with true
/// when they pay.
class JailDialog extends StatelessWidget {
  const JailDialog({super.key, required this.game, this.clock});

  final GameState game;

  /// Shows the time that is left, since the popup hides the player cards.
  final Widget? clock;

  @override
  Widget build(BuildContext context) {
    const fine = GamePlayer.jailFine;
    final player = game.currentPlayer;
    final canPay = game.canPayFine;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: GamePopup(
        title: 'Jail',
        corner: clock,
        child: Column(
          children: [
            PopupHero(
              background: const _CellPainter(),
              foreground: const _BarsPainter(),
              tag: formatMoney(fine),
              child: FittedBox(
                child: PlayerPawn(playerIndex: game.currentIndex, height: 100),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pay ${formatMoney(fine)} or go to jail!',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Buy your freedom and play on, or pass and miss your next '
              '${GamePlayer.jailSentence} turns.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ChangeCard(
                    leading: PlayerPawn(
                      playerIndex: game.currentIndex,
                      height: 34,
                    ),
                    label: canPay ? 'Your cash' : 'Not enough cash',
                    before: player.cash,
                    after: canPay ? player.cash - fine : null,
                    isWarning: !canPay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: _buildPassCard(textTheme)),
              ],
            ),
            const SizedBox(height: 18),
            OfferButtons(
              acceptLabel: 'Buy',
              acceptIcon: Icons.lock_open_rounded,
              canAccept: canPay,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassCard(TextTheme textTheme) => InfoPanel(
    child: Row(
      children: [
        const Icon(Icons.lock_rounded, color: AppColors.gold, size: 28),
        const SizedBox(width: 6),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'If you pass',
                  style: textTheme.bodySmall?.copyWith(
                    height: 1.15,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  'Miss ${GamePlayer.jailSentence} turns',
                  style: textTheme.titleMedium?.copyWith(
                    height: 1.15,
                    color: const Color(0xFFFF8F85),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Brick wall of a cell, lit from above.
class _CellPainter extends CustomPainter {
  const _CellPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = Offset.zero & size;
    canvas.drawRect(cell, Paint()..color = const Color(0xFF2E3856));

    const brickHeight = 17.0;
    const brickWidth = 42.0;
    for (var row = 0; row * brickHeight < size.height; row++) {
      final start = row.isEven ? 0.0 : -brickWidth / 2;
      for (var x = start; x < size.width; x += brickWidth) {
        final shade = (row * 3 + x ~/ brickWidth * 5) % 4 * 0.05;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x + 1,
              row * brickHeight + 1,
              brickWidth - 2,
              brickHeight - 2,
            ),
            const Radius.circular(3),
          ),
          Paint()
            ..color = Color.lerp(
              const Color(0xFF5A6A94),
              const Color(0xFF35416A),
              0.3 + shade * 4,
            )!,
        );
      }
    }

    final floor = Rect.fromLTRB(0, size.height * 0.8, size.width, size.height);
    canvas
      ..drawRect(floor, Paint()..color = const Color(0xFF1C2340))
      // Cone of light, fading out towards the floor.
      ..drawPath(
        Path()..addPolygon([
          Offset(size.width * 0.43, 0),
          Offset(size.width * 0.57, 0),
          Offset(size.width * 0.78, size.height),
          Offset(size.width * 0.22, size.height),
        ], true),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xB3FFE9A3), Color(0x1AFFE9A3)],
          ).createShader(cell),
      )
      ..drawRect(
        cell,
        Paint()
          ..shader = const RadialGradient(
            radius: 1.3,
            colors: [Color(0x000A0F28), Color(0xB30A0F28)],
            stops: [0.3, 1],
          ).createShader(cell),
      );
  }

  @override
  bool shouldRepaint(_CellPainter oldDelegate) => false;
}

/// Steel bars in front of the prisoner.
class _BarsPainter extends CustomPainter {
  const _BarsPainter();

  /// Even, so that no bar hides the prisoner in the middle.
  static const _barCount = 6;
  static const _steel = [
    Color(0xFF6F7C9C),
    Color(0xFFE9EEF9),
    Color(0xFF8B98B8),
    Color(0xFF4A5674),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.width / _barCount;
    for (var i = 0; i < _barCount; i++) {
      final bar = Rect.fromCenter(
        center: Offset(gap * (i + 0.5), size.height / 2),
        width: 9,
        height: size.height,
      );
      canvas
        ..drawRect(
          bar.translate(3, 0),
          Paint()..color = const Color(0x59000000),
        )
        ..drawRect(
          bar,
          Paint()
            ..shader = const LinearGradient(colors: _steel).createShader(bar),
        );
    }
    for (final y in [size.height * 0.13, size.height * 0.8]) {
      final rail = Rect.fromLTWH(0, y - 5, size.width, 10);
      canvas
        ..drawRect(
          rail.translate(0, 3),
          Paint()..color = const Color(0x59000000),
        )
        ..drawRect(
          rail,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _steel,
            ).createShader(rail),
        );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) => false;
}
