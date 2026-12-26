import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'city_colors.dart';
import 'turn_clock.dart';
import 'utility_icons.dart';

const _itemSize = Size(82, 70);
const _itemRadius = 14.0;

/// Lets a player choose the box to put up in the auction. Closes with its board
/// index.
class AddItemDialog extends StatelessWidget {
  const AddItemDialog({
    super.key,
    required this.game,
    required this.playerIndex,
  });

  final GameState game;
  final int playerIndex;

  @override
  Widget build(BuildContext context) {
    final player = game.players[playerIndex];
    final cities = player.cities.keys.toList()..sort();
    final textTheme = Theme.of(context).textTheme;

    return GamePopup(
      title: 'Add Item',
      corner: TurnClock(setup: game.setup),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PlayerPawn(playerIndex: playerIndex, height: 36),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  player.name == 'You' ? 'Your boxes' : '${player.name}: boxes',
                  style: textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            cities.isEmpty
                ? 'Nothing to add yet. Buy a box on the board first.'
                : 'Tap a box to add it to the auction.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final city in cities)
                AuctionItem(
                  tileIndex: city,
                  game: game,
                  onTap: () => Navigator.pop(context, city),
                ),
            ],
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Close',
            icon: Icons.close_rounded,
            style: PrimaryButtonStyle.red,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

/// A bought box, drawn like its tile on the board, with its value. Once
/// added it is marked with a cross, as a tap then removes it.
class AuctionItem extends StatelessWidget {
  const AuctionItem({
    super.key,
    required this.tileIndex,
    required this.game,
    required this.onTap,
    this.isAdded = false,
  });

  final int tileIndex;
  final GameState game;
  final VoidCallback onTap;
  final bool isAdded;

  @override
  Widget build(BuildContext context) {
    final tile = boardTiles[tileIndex];
    final (light, dark) = cityGroupColors[tile.group]!;
    final textTheme = Theme.of(context).textTheme;
    final level = game.levelOf(tileIndex);

    return Semantics(
      button: true,
      selected: isAdded,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: _itemSize.width,
              height: _itemSize.height,
              clipBehavior: Clip.antiAlias,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_itemRadius),
                border: Border.all(
                  color: isAdded ? Colors.white : const Color(0x66FFFFFF),
                  width: isAdded ? 3 : 1.5,
                ),
              ),
              decoration: BoxDecoration(
                color: dark,
                borderRadius: BorderRadius.circular(_itemRadius),
              ),
              child: Column(
                children: [
                  Container(
                    height: 25,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    color: light,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatMoney(game.purchasePriceOf(tileIndex)),
                        style: _shadowed(textTheme.titleSmall),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          children: [
                            if (utilityIcons[tile.type] case final icon?)
                              Icon(icon, size: 20, color: Colors.white),
                            Text(
                              tile.name,
                              style: _shadowed(textTheme.titleSmall)
                                  ?.copyWith(height: 1.15),
                            ),
                            if (level > 0)
                              Row(
                                children: [
                                  for (var star = 0; star < level; star++)
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: AppColors.gold,
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isAdded)
              Positioned(
                top: -6,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD42C36),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  TextStyle? _shadowed(TextStyle? style) => style?.copyWith(
    color: Colors.white,
    shadows: const [Shadow(color: Color(0x99000000), blurRadius: 3)],
  );
}

/// Empty dashed place that opens the list of boxes to add.
class AddItemSlot extends StatelessWidget {
  const AddItemSlot({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: CustomPaint(
      foregroundPainter: const _DashedBorderPainter(),
      child: Material(
        color: const Color(0x26F8D568),
        borderRadius: BorderRadius.circular(_itemRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(_itemRadius),
          onTap: onTap,
          child: SizedBox.fromSize(
            size: _itemSize,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    const Icon(
                      Icons.add_circle_rounded,
                      size: 30,
                      color: AppColors.gold,
                    ),
                    Text(
                      'Add Item',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(height: 1.2, color: AppColors.buttonRim),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  static const _dash = 7.0;
  static const _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(_itemRadius - 1),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.buttonRim;
    for (final metric in border.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
