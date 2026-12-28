import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/night_background.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_setup.dart';
import '../../domain/game_state.dart';
import '../providers/game_providers.dart';
import '../widgets/auction_dialog.dart';
import '../widgets/bonus_flight.dart';
import '../widgets/chance_dialog.dart';
import '../widgets/city_dialogs.dart';
import '../widgets/game_board.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/game_header.dart';
import '../widgets/jail_dialog.dart';
import '../widgets/player_panel.dart';
import '../widgets/turn_clock.dart';
import '../widgets/turn_controls.dart';

/// Plays one game with the chosen [setup].
class GamePage extends ConsumerWidget {
  const GamePage({super.key, required this.setup, this.onFinished});

  /// Height of everything except the board, in the compact layout.
  static const _fixedHeight = 306.0;

  /// Extra height the larger panels need.
  static const _roomyExtra = 105.0;

  final GameSetup setup;

  /// Called once with every game that is played to its end.
  final ValueChanged<GameState>? onFinished;

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => const LeaveGameDialog(),
    );
    if (!(leave ?? false) || !context.mounted) return;
    unawaited(setup.match?.leave());
    Navigator.pop(context);
  }

  /// Asks the current player about the tile they have landed on.
  Future<void> _showOffer(
    BuildContext context,
    WidgetRef ref,
    GameState game,
  ) async {
    final clock = TurnClock(setup: setup);
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => switch (game.currentPlayer.tile.type) {
        TileType.jail => JailDialog(game: game, clock: clock),
        TileType.chance => ChanceDialog(game: game, clock: clock),
        _ => CityOfferDialog(game: game, clock: clock),
      },
    );
    // The game has closed the popup, because the time ran out.
    if (accepted == null || !context.mounted) return;
    ref.read(gameControllerProvider(setup).notifier).decide(accept: accepted);
  }

  Future<void> _showCity(
    BuildContext context,
    WidgetRef ref,
    int tileIndex,
  ) async {
    final provider = gameControllerProvider(setup);
    final upgrade = await showDialog<bool>(
      context: context,
      builder: (_) =>
          CityDetailsDialog(game: ref.read(provider), tileIndex: tileIndex),
    );
    if ((upgrade ?? false) && context.mounted) {
      ref.read(provider.notifier).upgrade(tileIndex);
    }
  }

  void _closePopups(BuildContext context) {
    final page = ModalRoute.of(context);
    Navigator.popUntil(context, (route) => route == page);
  }

  Future<void> _showResult(
    BuildContext context,
    WidgetRef ref,
    GameState game,
  ) async {
    // A leave question or city card may be open; the game is over.
    _closePopups(context);

    final playAgain = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameOverDialog(game: game),
    );
    if (!context.mounted) return;
    if (playAgain ?? false) {
      ref.invalidate(gameControllerProvider(setup));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gameControllerProvider(setup);
    final game = ref.watch(provider);
    ref.listen(provider, (previous, next) {
      // While this page fades out, its popups would close the pages below.
      if (!(ModalRoute.of(context)?.isActive ?? false)) return;
      if (next.phase == previous?.phase) return;
      const withPopup = [TurnPhase.deciding, TurnPhase.chance];
      // The answer may also have come from another phone, after the time.
      if (previous != null &&
          withPopup.contains(previous.phase) &&
          previous.isLocal(previous.currentIndex) &&
          (next.secondsLeft <= 0 || setup.match != null)) {
        _closePopups(context);
      }
      if (previous?.phase == TurnPhase.auction) _closePopups(context);
      if (next.phase == TurnPhase.auction) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AuctionDialog(setup: setup),
        );
      }
      if (withPopup.contains(next.phase) && next.isLocal(next.currentIndex)) {
        _showOffer(context, ref, next);
      }
      if (next.phase == TurnPhase.finished) {
        onFinished?.call(next);
        _showResult(context, ref, next);
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(context);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Scaffold(
            body: NightBackground(
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        minWidth: constraints.maxWidth,
                      ),
                      child: _buildContent(
                        context,
                        game,
                        constraints.biggest,
                        onRoll: ref.read(provider.notifier).roll,
                        onCityTap: (index) => _showCity(context, ref, index),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    GameState game,
    Size available, {
    required VoidCallback onRoll,
    required ValueChanged<int> onCityTap,
  }) {
    final width = math.min(available.width, 640.0);
    final boardSize = math.min(
      width - 16,
      math.max(available.height - _fixedHeight, 264.0),
    );
    final isRoomy = available.height - _fixedHeight - boardSize >= _roomyExtra;

    return BonusFlight(
      game: game,
      builder: (keys, flight) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: width,
            child: GameHeader(
              game: game,
              onLeave: () => _confirmLeave(context),
            ),
          ),
          SizedBox(
            width: width,
            child: _buildPlayers(game, isRoomy, keys.players, flight),
          ),
          GameBoard(
            bonusKey: keys.badge,
            game: game,
            size: boardSize,
            onCityTap: onCityTap,
          ),
          Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: TurnControls(game: game, isRoomy: isRoomy, onRoll: onRoll),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayers(
    GameState game,
    bool isRoomy,
    List<GlobalKey> keys,
    Animation<double> flight,
  ) {
    final layout = !isRoomy
        ? PlayerPanelLayout.compact
        : game.players.length <= 2
        ? PlayerPanelLayout.wide
        : PlayerPanelLayout.tall;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          for (final (index, player) in game.players.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: BonusReceiver(
                key: keys[index],
                flight: flight,
                isReceiving: index == game.currentIndex,
                player: player,
                builder: (player) => PlayerPanel(
                  player: player,
                  playerIndex: index,
                  goal: game.setup.netWorthGoal,
                  isCurrent: index == game.currentIndex,
                  secondsLeft: index == game.currentIndex
                      ? game.secondsLeft
                      : GameState.turnSeconds,
                  layout: layout,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
