import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'city_hero.dart';
import 'rent_table.dart';

/// Offers the city the current player is on: to buy it when it is free, or to
/// upgrade it when it is theirs. Closes with true when they accept.
class CityOfferDialog extends StatelessWidget {
  const CityOfferDialog({super.key, required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final player = game.currentPlayer;
    final index = player.position;
    final tile = player.tile;
    final group = tile.group!;
    final isUpgrade = game.ownerOf(index) != null;

    // What the player will have after accepting.
    final level = isUpgrade ? game.levelOf(index) + 1 : 0;
    final cost = isUpgrade ? group.upgradeCost(level) : tile.price!;
    final canPay = player.cash >= cost;
    final cities = player.citiesIn(group) + (isUpgrade ? 0 : 1);
    final rent = isUpgrade ? group.rentAtLevel(level) : group.rents[cities - 1];

    return PopScope(
      canPop: false,
      child: GamePopup(
        title: tile.name,
        child: Column(
          children: [
            if (isUpgrade)
              CityHero.tower(group: group, amount: cost, level: level)
            else
              CityHero.sale(group: group, amount: cost),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ChangeCard(
                    leading: PlayerPawn(
                      playerIndex: game.currentIndex,
                      height: 34,
                    ),
                    label: canPay ? 'Your cash' : 'Not enough cash',
                    before: player.cash,
                    after: canPay ? player.cash - cost : null,
                    isWarning: !canPay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ChangeCard(
                    leading: const Icon(
                      Icons.home_rounded,
                      color: AppColors.gold,
                      size: 30,
                    ),
                    label: 'Rent you get',
                    before: game.rentOf(index),
                    after: rent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            RentTable(
              tileIndex: index,
              ownedCities: {...player.cities.keys, index},
              level: level,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Pass',
                    icon: Icons.close_rounded,
                    style: PrimaryButtonStyle.red,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Opacity(
                    opacity: canPay ? 1 : 0.45,
                    child: PrimaryButton(
                      label: isUpgrade ? 'Upgrade' : 'Buy',
                      icon: isUpgrade
                          ? Icons.arrow_upward_rounded
                          : Icons.check_rounded,
                      style: PrimaryButtonStyle.green,
                      onPressed: canPay
                          ? () => Navigator.pop(context, true)
                          : null,
                    ),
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

/// Price, owner and rents of any city. Closes with true when the current
/// player wants to upgrade it.
class CityDetailsDialog extends StatelessWidget {
  const CityDetailsDialog({
    super.key,
    required this.game,
    required this.tileIndex,
  });

  final GameState game;
  final int tileIndex;

  @override
  Widget build(BuildContext context) {
    final tile = boardTiles[tileIndex];
    final group = tile.group!;
    final owner = game.ownerOf(tileIndex);
    final level = game.levelOf(tileIndex);
    final textTheme = Theme.of(context).textTheme;

    return GamePopup(
      title: tile.name,
      onClose: () => Navigator.pop(context),
      child: Column(
        children: [
          CityHero.tower(group: group, amount: tile.price!, level: level),
          const SizedBox(height: 10),
          _Panel(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (owner == null)
                  const Icon(Icons.sell_rounded, color: AppColors.gold)
                else
                  PlayerPawn(playerIndex: owner, height: 34),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      owner == null
                          ? 'For sale'
                          : 'Owned by ${game.players[owner].name}',
                      style: textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          RentTable(
            tileIndex: tileIndex,
            ownedCities: owner == null
                ? const {}
                : game.players[owner].cities.keys.toSet(),
            level: level,
          ),
          const SizedBox(height: 16),
          if (game.canRoll && game.canUpgrade(tileIndex))
            PrimaryButton(
              label: 'Upgrade ${formatMoney(group.upgradeCost(level + 1))}',
              icon: Icons.arrow_upward_rounded,
              style: PrimaryButtonStyle.green,
              onPressed: () => Navigator.pop(context, true),
            )
          else
            Text(
              level == CityGroup.maxLevel
                  ? 'Fully upgraded'
                  : 'Own every city of this colour to upgrade. '
                        'An upgrade costs as much as its new rent.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.borderColor});

  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0x80090C2C),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: borderColor ?? const Color(0x33FFFFFF),
        width: 1.5,
      ),
    ),
    child: child,
  );
}

/// An amount now and, after an arrow, what it will become.
class _ChangeCard extends StatelessWidget {
  const _ChangeCard({
    required this.leading,
    required this.label,
    required this.before,
    required this.after,
    this.isWarning = false,
  });

  final Widget leading;
  final String label;
  final int before;
  final int? after;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    const warning = Color(0xFFFF8F85);
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.titleMedium?.copyWith(height: 1.15);

    return _Panel(
      borderColor: isWarning ? warning : null,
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
                      color: isWarning ? warning : AppColors.textSecondary,
                    ),
                  ),
                  Row(
                    children: [
                      Text(formatMoney(before), style: valueStyle),
                      if (after case final after?) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          formatMoney(after),
                          style: valueStyle?.copyWith(
                            color: AppColors.buttonRim,
                          ),
                        ),
                      ],
                    ],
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
