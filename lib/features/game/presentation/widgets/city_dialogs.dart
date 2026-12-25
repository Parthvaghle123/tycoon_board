import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'city_hero.dart';
import 'offer_widgets.dart';
import 'rent_table.dart';
import 'utility_icons.dart';

/// Offers the city the current player is on: to buy it when it is free, or to
/// upgrade it when it is theirs. Closes with true when they accept.
class CityOfferDialog extends StatelessWidget {
  const CityOfferDialog({super.key, required this.game, this.clock});

  final GameState game;

  /// Shows the time that is left, since the popup hides the player cards.
  final Widget? clock;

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
        corner: clock,
        child: Column(
          children: [
            if (isUpgrade)
              CityHero.tower(group: group, amount: cost, level: level)
            else
              CityHero.sale(
                group: group,
                amount: cost,
                icon: utilityIcons[tile.type],
              ),
            const SizedBox(height: 10),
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
                    after: canPay ? player.cash - cost : null,
                    isWarning: !canPay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChangeCard(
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
            OfferButtons(
              acceptLabel: isUpgrade ? 'Upgrade' : 'Buy',
              acceptIcon: isUpgrade
                  ? Icons.arrow_upward_rounded
                  : Icons.check_rounded,
              canAccept: canPay,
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
          if (utilityIcons[tile.type] case final icon?)
            CityHero.utility(group: group, amount: tile.price!, icon: icon)
          else
            CityHero.tower(group: group, amount: tile.price!, level: level),
          const SizedBox(height: 10),
          InfoPanel(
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
              switch (tile.type) {
                _ when !group.isUpgradeable =>
                  'The rent grows with each one you own.',
                _ when level == CityGroup.maxLevel => 'Fully upgraded',
                _ =>
                  'Own every city of this colour to upgrade. '
                      'An upgrade costs as much as its new rent.',
              },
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
