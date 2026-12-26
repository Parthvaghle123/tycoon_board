import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/game_setup.dart';
import '../../domain/game_state.dart';
import '../providers/game_providers.dart';
import 'auction_items.dart';
import 'turn_clock.dart';

/// The auction of the player who has landed on AUCTION. All players are shown,
/// but only the one whose turn it is has buttons. The page closes it when the
/// auction is over.
class AuctionDialog extends ConsumerStatefulWidget {
  const AuctionDialog({super.key, required this.setup});

  final GameSetup setup;

  @override
  ConsumerState<AuctionDialog> createState() => _AuctionDialogState();
}

class _AuctionDialogState extends ConsumerState<AuctionDialog> {
  /// While a player looks through their boxes, only that list is visible.
  bool _isAdding = false;

  Future<void> _addItem(GameState game) async {
    setState(() => _isAdding = true);
    final item = await showDialog<int>(
      context: context,
      // This popup has already darkened the page.
      barrierColor: Colors.transparent,
      builder: (_) =>
          AddItemDialog(game: game, playerIndex: game.auction!.activeIndex),
    );
    if (!mounted) return;
    setState(() => _isAdding = false);
    if (item != null) {
      ref.read(gameControllerProvider(widget.setup).notifier).offerItem(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = widget.setup;
    final provider = gameControllerProvider(setup);
    final game = ref.watch(provider);
    // The next turn may start while the popup is still fading out.
    if (game.auction == null) return const SizedBox.shrink();

    final controller = ref.read(provider.notifier);
    final host = game.currentIndex;
    final count = game.players.length;

    return PopScope(
      canPop: false,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: _isAdding ? 0 : 1,
        child: GamePopup(
          title: 'Auction',
          corner: TurnClock(setup: setup),
          child: Column(
            children: [
              _Banner(game: game),
              const SizedBox(height: 12),
              _PlayerSeat(
                game: game,
                index: host,
                controller: controller,
                onAddItem: () => _addItem(game),
              ),
              if (count > 1)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 3),
                  child: Icon(
                    Icons.swap_vert_circle_rounded,
                    color: AppColors.gold,
                    size: 36,
                  ),
                ),
              for (var i = 1; i < count; i++)
                Padding(
                  padding: EdgeInsets.only(top: i > 1 ? 8 : 0),
                  child: _PlayerSeat(
                    game: game,
                    index: (host + i) % count,
                    controller: controller,
                    onAddItem: () => _addItem(game),
                  ),
                ),
              if (game.isLocal(game.auction!.activeIndex)) ...[
                const SizedBox(height: 16),
                PrimaryButton(
                  label: game.isHostActive ? 'Cancel Auction' : 'Cancel',
                  icon: Icons.close_rounded,
                  style: PrimaryButtonStyle.red,
                  onPressed: controller.leaveAuction,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Says who acts now, and what they can do.
class _Banner extends StatelessWidget {
  const _Banner({required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final player = game.auctionPlayer;
    final textTheme = Theme.of(context).textTheme;
    final hasOffers = game.auction!.offers.length > 1;
    final (title, detail) = switch (player) {
      GamePlayer(isAi: true) => ('The robot is thinking…', 'Please wait.'),
      _ when !game.isLocal(game.auction!.activeIndex) => (
        'Choosing…',
        'Please wait.',
      ),
      _ when game.isHostChoosing && hasOffers => (
        'Choose a trade',
        'Tap Trade next to the box you want.',
      ),
      _ when game.isHostChoosing => (
        'No trade this time',
        'Nobody has offered you a box.',
      ),
      _ when game.isHostActive => (
        'Add your box',
        'The others can then offer theirs for it.',
      ),
      _ => ('Offer your box', 'Add one of your boxes for the swap, or cancel.'),
    };

    return Row(
      children: [
        PlayerPawn(playerIndex: game.auction!.activeIndex, height: 50),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.isAi || player.name == 'You'
                      ? title
                      : '${player.name}: $title',
                  style: textTheme.titleMedium?.copyWith(
                    height: 1.2,
                    color: AppColors.buttonRim,
                  ),
                ),
                Text(
                  detail,
                  style: textTheme.bodyMedium?.copyWith(height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One player at the auction, with the box they have put up.
class _PlayerSeat extends StatelessWidget {
  const _PlayerSeat({
    required this.game,
    required this.index,
    required this.controller,
    required this.onAddItem,
  });

  final GameState game;
  final int index;
  final GameController controller;
  final VoidCallback onAddItem;

  bool get _isActive => index == game.auction!.activeIndex;
  int? get _item => game.auction!.offers[index];
  bool get _hasLeft => game.auction!.left.contains(index);

  @override
  Widget build(BuildContext context) {
    final (light, dark) = playerColors[index];

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: _hasLeft ? 0.5 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: _isActive ? AppColors.buttonRim : const Color(0xFF555C86),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _isActive ? AppColors.buttonEdge : const Color(0xFF10132F),
              offset: const Offset(0, 4),
            ),
            if (_isActive)
              const BoxShadow(color: Color(0x73FFC42E), blurRadius: 14),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15.5),
          child: ColoredBox(
            color: const Color(0xFF12163A),
            child: Column(
              children: [
                _buildHeader(context, light, dark),
                if (!_hasLeft)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 9, 9, 8),
                    child: _buildItem(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color light, Color dark) {
    final player = game.players[index];
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(height: 1.1, color: Colors.white);
    final (icon, status) = switch (null) {
      _ when _hasLeft && player.cities.isEmpty => (
        Icons.block_rounded,
        'No boxes',
      ),
      _ when _hasLeft => (Icons.close_rounded, 'Cancelled'),
      _ when _item != null => (Icons.check_rounded, 'Added'),
      _ when _isActive => (Icons.touch_app_rounded, 'Now'),
      _ => (Icons.hourglass_top_rounded, 'Waiting'),
    };

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(light, dark, 0.45)!, dark],
        ),
      ),
      child: Row(
        children: [
          PlayerPawn(playerIndex: index, height: 27),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                player.name,
                style: style?.copyWith(
                  fontSize: 16,
                  shadows: const [
                    Shadow(color: Color(0x80000000), offset: Offset(0, 1.5)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _item != null
                      ? const Color(0xFF27A84A)
                      : const Color(0x8C060A20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(status, style: style?.copyWith(fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context) {
    final item = _item;
    if (item == null) {
      return AddItemSlot(
        key: ValueKey('add-item-$index'),
        // Nobody can add something for another player, or for the robot.
        onTap: _isActive && game.isLocal(index) ? onAddItem : null,
      );
    }

    final canTrade =
        game.canTradeWith(index) && game.isLocal(game.currentIndex);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: BoxDeed(tileIndex: item, game: game),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: canTrade
              ? PrimaryButton(
                  label: 'Trade',
                  style: PrimaryButtonStyle.green,
                  onPressed: () => controller.tradeWith(index),
                )
              : const Icon(
                  Icons.gavel_rounded,
                  size: 40,
                  color: Color(0x40F8D568),
                ),
        ),
      ],
    );
  }
}
