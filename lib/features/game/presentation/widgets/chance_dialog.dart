import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'city_colors.dart';
import 'offer_widgets.dart';
import 'popup_hero.dart';
import 'utility_icons.dart';

/// Shows the card that the current player has drawn on "?".
class ChanceDialog extends StatelessWidget {
  const ChanceDialog({super.key, required this.game, this.clock});

  final GameState game;

  /// Shows the time that is left, since the popup hides the player cards.
  final Widget? clock;

  @override
  Widget build(BuildContext context) {
    final before = game.currentPlayer.cash;
    final change = game.applyChanceCard().currentPlayer.cash - before;

    return switch (game.chanceCard!) {
      CashWon() => _build(
        context,
        color: const Color(0xFF1FA34A),
        icon: Icons.savings_rounded,
        tag: '+${formatMoney(change)}',
        headline: 'You win ${formatMoney(change)}!',
        detail: 'Lucky you! The bank pays you.',
        panels: [_buildCash(before, before + change)],
        button: 'Collect',
        buttonIcon: Icons.check_rounded,
      ),
      CashLost() => _build(
        context,
        color: const Color(0xFFD5303A),
        icon: Icons.money_off_rounded,
        tag: '-${formatMoney(-change)}',
        headline: 'You lose ${formatMoney(-change)}!',
        detail: 'Bad luck! You pay the bank.',
        panels: [_buildCash(before, before + change)],
        button: 'Pay',
        buttonIcon: Icons.check_rounded,
      ),
      MoveToTile(:final tileIndex) => _buildMove(context, tileIndex),
    };
  }

  Widget _buildMove(BuildContext context, int tileIndex) {
    final tile = boardTiles[tileIndex];
    final owner = game.ownerOf(tileIndex);
    final ownerName = owner == null ? null : game.players[owner].name;
    final cost = owner == null ? tile.price! : game.rentOf(tileIndex);

    return _build(
      context,
      color: cityGroupColors[tile.group]!.$2,
      icon: utilityIcons[tile.type] ?? Icons.location_city_rounded,
      tag: tile.name,
      headline: 'Go to ${tile.name}!',
      detail: ownerName != null
          ? 'You move there and pay rent to $ownerName.'
          : game.currentPlayer.cash < cost
          ? 'You move there, but it costs more than you have.'
          : 'You move there and can buy it.',
      panels: [
        _InfoCard(
          leading: const Icon(
            Icons.sell_rounded,
            color: AppColors.gold,
            size: 28,
          ),
          label: owner == null ? 'Price' : 'Rent',
          value: formatMoney(cost),
        ),
        _InfoCard(
          leading: owner == null
              ? const Icon(Icons.flag_rounded, color: AppColors.gold, size: 28)
              : PlayerPawn(playerIndex: owner, height: 34),
          label: 'Owner',
          value: ownerName ?? 'Nobody',
        ),
      ],
      button: 'Go',
      buttonIcon: Icons.arrow_forward_rounded,
    );
  }

  Widget _buildCash(int before, int after) => ChangeCard(
    leading: PlayerPawn(playerIndex: game.currentIndex, height: 34),
    label: 'Your cash',
    before: before,
    after: after,
  );

  Widget _build(
    BuildContext context, {
    required Color color,
    required IconData icon,
    required String tag,
    required String headline,
    required String detail,
    required List<Widget> panels,
    required String button,
    required IconData buttonIcon,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: GamePopup(
        title: 'Chance',
        corner: clock,
        child: Column(
          children: [
            PopupHero(
              background: _RaysPainter(color),
              tag: tag,
              child: FittedBox(
                child: _FlippingCard(color: color, icon: icon),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final (index, panel) in panels.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(child: panel),
                ],
              ],
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: button,
              icon: buttonIcon,
              style: PrimaryButtonStyle.green,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.leading,
    required this.label,
    required this.value,
  });

  final Widget leading;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InfoPanel(
      child: Row(
        children: [
          leading,
          const SizedBox(width: 6),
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
                      height: 1.15,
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

/// The "?" card of the board, which turns over to show what was drawn.
class _FlippingCard extends StatelessWidget {
  const _FlippingCard({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1100),
    curve: const Interval(0.35, 1, curve: Curves.easeInOutBack),
    builder: (context, turn, _) {
      final isOpen = turn > 0.5;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0015)
          // The open side starts edge-on too, so that it is not mirrored.
          ..rotateY((isOpen ? turn - 1 : turn) * math.pi),
        child: isOpen ? _buildOpen() : _buildClosed(),
      );
    },
  );

  Widget _buildClosed() => _buildFace(
    colors: const [Colors.white, Color(0xFFCBD6EA)],
    edge: const Color(0xFF8E9BB8),
    child: const Text(
      '?',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: 84,
        height: 1.1,
        fontWeight: FontWeight.w800,
        color: Color(0xFF37415C),
      ),
    ),
  );

  Widget _buildOpen() => _buildFace(
    colors: [Color.lerp(color, Colors.white, 0.35)!, color],
    edge: Color.lerp(color, Colors.black, 0.4)!,
    child: Icon(
      icon,
      size: 72,
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x73000000), offset: Offset(0, 4))],
    ),
  );

  Widget _buildFace({
    required List<Color> colors,
    required Color edge,
    required Widget child,
  }) => Container(
    width: 96,
    height: 112,
    margin: const EdgeInsets.only(bottom: 7),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ),
      border: Border.all(color: Colors.white, width: 4),
      boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 7))],
    ),
    child: child,
  );
}

/// Rays of light behind the card, in the colour of what was drawn.
class _RaysPainter extends CustomPainter {
  const _RaysPainter(this.color);

  static const _rayCount = 16;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = Offset.zero & size;
    final center = size.center(const Offset(0, -6));
    final dark = Color.lerp(color, const Color(0xFF0A0F28), 0.6)!;
    canvas
      ..drawRect(scene, Paint()..color = dark)
      ..save()
      ..clipRect(scene);

    final rays = Path();
    const step = 2 * math.pi / _rayCount;
    for (var i = 0; i < _rayCount; i++) {
      rays.addPolygon([
        center,
        center + Offset.fromDirection((i - 0.25) * step, size.width),
        center + Offset.fromDirection((i + 0.25) * step, size.width),
      ], true);
    }
    canvas
      ..drawPath(rays, Paint()..color = color.withValues(alpha: 0.45))
      ..drawRect(
        scene,
        Paint()
          ..shader = const RadialGradient(
            radius: 0.9,
            colors: [Color(0x99FFF3C4), Color(0x00FFF3C4)],
          ).createShader(scene),
      );

    // A fixed seed keeps the sparkles in place between repaints.
    final random = math.Random(5);
    for (var i = 0; i < 18; i++) {
      final fromSide = random.nextDouble() * size.width * 0.3;
      canvas.drawCircle(
        Offset(
          i.isEven ? fromSide : size.width - fromSide,
          random.nextDouble() * size.height,
        ),
        1.5 + random.nextDouble() * 2.5,
        Paint()..color = const Color(0xCCFFE48A),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => oldDelegate.color != color;
}
