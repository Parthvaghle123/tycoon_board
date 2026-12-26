import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/game_setup.dart';
import '../../domain/game_state.dart';
import '../providers/game_providers.dart';
import 'auction_items.dart';
import 'turn_clock.dart';

/// Lets all players offer their cities and swap them with the player who has
/// landed on AUCTION. The page closes it when the auction is over.
class AuctionDialog extends ConsumerWidget {
  const AuctionDialog({super.key, required this.setup});

  final GameSetup setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gameControllerProvider(setup);
    final game = ref.watch(provider);
    // The next turn may start while the popup is still fading out.
    if (game.auction == null) return const SizedBox.shrink();

    final controller = ref.read(provider.notifier);
    final host = game.currentIndex;
    final textTheme = Theme.of(context).textTheme;
    final hasRobot = game.players.any((player) => player.isAi);

    return PopScope(
      canPop: false,
      child: GamePopup(
        title: 'Auction',
        corner: TurnClock(setup: setup),
        child: Column(
          children: [
            Text(
              'Swap a box!',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            Text(
              game.players.length == 1
                  ? 'There is nobody to swap with in a 1 player game.'
                  : hasRobot
                  ? 'Add one box of yours and one of the robot’s.'
                  : 'Everyone can add one box to swap.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            _PlayerOffer(game: game, index: host, controller: controller),
            if (game.players.length > 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Icon(
                  Icons.swap_vert_circle_rounded,
                  color: AppColors.gold,
                  size: 34,
                ),
              ),
            for (var i = 1; i < game.players.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _PlayerOffer(
                  game: game,
                  index: (host + i) % game.players.length,
                  controller: controller,
                ),
              ),
            // The robot's auction is left with the button of the person.
            if (!game.currentPlayer.isAi) ...[
              const SizedBox(height: 6),
              PrimaryButton(
                label: 'Cancel Auction',
                icon: Icons.close_rounded,
                style: PrimaryButtonStyle.red,
                onPressed: () => controller.leaveAuction(host),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One player with their cities, and the next step of the swap with the host.
class _PlayerOffer extends StatelessWidget {
  const _PlayerOffer({
    required this.game,
    required this.index,
    required this.controller,
  });

  final GameState game;
  final int index;
  final GameController controller;

  bool get _isHost => index == game.currentIndex;

  @override
  Widget build(BuildContext context) {
    final player = game.players[index];
    final isIn = game.isInAuction(index);
    final color = playerColors[index].$1;
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: isIn ? 1 : 0.45,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0x80090C2C),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _isHost ? AppColors.buttonRim : color,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlayerPawn(playerIndex: index, height: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    player.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                ),
                if (isIn && !_isHost && !player.isAi) ...[
                  const SizedBox(width: 8),
                  _SmallButton(
                    label: 'Cancel',
                    style: PrimaryButtonStyle.red,
                    onPressed: () => controller.leaveAuction(index),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (!isIn)
              Text('Cancelled', style: textTheme.bodyMedium)
            else
              _buildItem(context),
            if (isIn && !_isHost) ...[
              const SizedBox(height: 8),
              _buildStep(textTheme),
            ],
          ],
        ),
      ),
    );
  }

  /// The box this player offers, or the place to add one.
  Widget _buildItem(BuildContext context) {
    final city = game.offerOf(index).firstOrNull;
    if (city != null) {
      return AuctionItem(
        tileIndex: city,
        game: game,
        isAdded: true,
        onTap: () => controller.toggleOffer(city),
      );
    }
    return AddItemSlot(
      key: ValueKey('add-item-$index'),
      onTap: () async {
        final picked = await showDialog<int>(
          context: context,
          builder: (_) => AddItemDialog(game: game, playerIndex: index),
        );
        if (picked != null) controller.toggleOffer(picked);
      },
    );
  }

  Widget _buildStep(TextTheme textTheme) {
    final player = game.players[index];
    final host = game.currentPlayer;
    final step = game.tradeStepWith(index);
    final hasRobot = player.isAi || host.isAi;

    return Row(
      children: [
        Expanded(
          child: Text(
            switch (step) {
              TradeStep.offer when game.offerOf(index).isEmpty =>
                'No item added yet',
              TradeStep.offer when host.name == 'You' => 'Now add your item',
              TradeStep.offer => 'Waiting for an item of ${host.name}',
              TradeStep.refused =>
                'The robot wants a box worth '
                    '${formatMoney(game.offerValueOf(player.isAi ? index : game.currentIndex))} or more',
              TradeStep.accept => '${player.name}, do you accept?',
              TradeStep.confirm when hasRobot => 'The robot agrees',
              TradeStep.confirm => 'Accepted! ${host.name}, confirm',
            },
            style: textTheme.bodyMedium?.copyWith(
              height: 1.2,
              color: switch (step) {
                TradeStep.offer => AppColors.textSecondary,
                TradeStep.refused => const Color(0xFFFF8F85),
                _ => AppColors.buttonRim,
              },
            ),
          ),
        ),
        if (step == TradeStep.accept)
          _SmallButton(
            label: 'Accept',
            style: PrimaryButtonStyle.blue,
            onPressed: () => controller.acceptTrade(index),
          )
        else if (step == TradeStep.confirm)
          _SmallButton(
            label: 'Trade',
            style: PrimaryButtonStyle.green,
            onPressed: () => controller.tradeWith(index),
          ),
      ],
    );
  }
}

/// Compact version of [PrimaryButton] for use inside a player's box.
class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.style,
    required this.onPressed,
  });

  final String label;
  final PrimaryButtonStyle style;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: style.face,
        ),
        border: Border.all(color: AppColors.buttonRim, width: 2),
        boxShadow: [BoxShadow(color: style.edge, offset: const Offset(0, 4))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Container(
              height: 38,
              constraints: const BoxConstraints(minWidth: 72),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
