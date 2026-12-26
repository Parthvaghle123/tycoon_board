import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../quick_play/domain/quick_play_mode.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_setup.dart';
import '../../domain/game_state.dart';

/// Rolls the die. Overridden in tests to get known results.
final dieProvider = Provider<int Function()>((ref) {
  final random = Random();
  return () => random.nextInt(6) + 1;
});

/// Draws the card for "?" from the tiles the player can be sent to.
/// Overridden in tests to get known results.
final chanceProvider = Provider<ChanceCard Function(List<int> targets)>((ref) {
  final random = Random();
  return (targets) => ChanceCard.draw(random, targets);
});

final gameControllerProvider = NotifierProvider.autoDispose
    .family<GameController, GameState, GameSetup>(GameController.new);

/// Runs one game: whose turn it is, the die and the pawns' positions.
class GameController extends Notifier<GameState> {
  GameController(this.setup);

  final GameSetup setup;
  Timer? _timer;
  Timer? _clock;
  Completer<bool>? _decision;

  /// Cash the AI keeps when it buys or upgrades.
  static const _aiReserve = 150;

  @override
  GameState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _clock?.cancel();
    });
    _startClock();
    final mode = setup.mode;
    final isDebugGame = mode == QuickPlayMode.onePlayer;
    if (isDebugGame) unawaited(_playDebugTurn());
    return GameState(
      setup: setup,
      // Nobody can roll until the debug turn is over.
      phase: isDebugGame ? TurnPhase.landed : TurnPhase.ready,
      players: mode == QuickPlayMode.ai
          ? const [
              GamePlayer(name: 'You'),
              GamePlayer(name: 'Robot', isAi: true),
            ]
          : [
              for (var i = 1; i <= mode.playerCount; i++)
                GamePlayer(name: 'Player $i', cash: mode.startingCash),
            ],
    );
  }

  void roll() {
    if (state.canRoll) unawaited(_playTurn());
  }

  /// Answers the offer that the current player has got, or confirms their
  /// "?" card.
  void decide({required bool accept}) {
    final decision = _decision;
    _decision = null;
    decision?.complete(accept);
  }

  /// Upgrades one of the current player's cities before they roll.
  void upgrade(int tileIndex) {
    if (state.canRoll) state = state.upgradeCity(tileIndex);
  }

  /// Puts up a city of the player whose turn it is in the auction.
  void offerItem(int tileIndex) {
    if (!_isPersonInAuction) return;
    state = state.offerItem(tileIndex);
    unawaited(_playAuctionAsAi());
  }

  /// Swaps with the player at [partner], which ends the auction.
  void tradeWith(int partner) {
    if (!_isPersonInAuction || !state.canTradeWith(partner)) return;
    state = state.tradeWith(partner);
    decide(accept: true);
  }

  /// Cancels the auction for the player whose turn it is in it, or for all
  /// when that is the host.
  void leaveAuction() {
    if (_isPersonInAuction) _leaveAuction();
  }

  void _leaveAuction() {
    state = state.leaveAuction();
    if (state.isAuctionOver) {
      decide(accept: false);
    } else {
      unawaited(_playAuctionAsAi());
    }
  }

  bool get _isInAuction =>
      state.phase == TurnPhase.auction && _decision != null;

  bool get _isPersonInAuction => _isInAuction && !state.auctionPlayer.isAi;

  /// The robot chooses for itself when its turn in the auction comes.
  Future<void> _playAuctionAsAi() async {
    if (!_isInAuction || !state.auctionPlayer.isAi) return;
    await _wait(1200);
    if (!_isInAuction || !state.auctionPlayer.isAi) return;

    if (state.isHostChoosing) {
      final partner = state.robotPartner;
      state = partner == null ? state.leaveAuction() : state.tradeWith(partner);
      decide(accept: partner != null);
    } else if (state.robotItem case final item?) {
      state = state.offerItem(item);
    } else {
      // The host then sees that there is no trade, and closes the auction.
      state = state.leaveAuction();
    }
  }

  /// Counts down the time of a turn. It only runs while the game waits for the
  /// player, not while the die rolls or the pawn walks.
  void _startClock() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isWaiting) return;
      state = state.copyWith(secondsLeft: state.secondsLeft - 1);
      if (state.secondsLeft <= 0) _onTimeRanOut();
    });
  }

  void _onTimeRanOut() {
    if (_isPersonInAuction && !state.isHostActive) {
      // Only this player is out; the others go on.
      _leaveAuction();
      return;
    }
    final hasPopup = !state.canRoll;
    state = state.copyWith(event: const TimeRanOut());
    if (hasPopup) {
      // Counts as a pass; a "?" card is applied all the same. The turn then
      // ends by itself.
      decide(accept: false);
    } else {
      unawaited(_finishTurn());
    }
  }

  /// The debug game starts with a visit to "?" and then to AUCTION, to try
  /// them without having to roll the right numbers.
  Future<void> _playDebugTurn() async {
    for (final type in [TileType.chance, TileType.auction]) {
      await _wait(1000);
      state = state
          .jumpTo(boardTiles.indexWhere((tile) => tile.type == type))
          .copyWith(phase: TurnPhase.landed);
      await _wait(600);
      await _visitTile();
      // Shows what the visit has led to.
      state = state.copyWith(phase: TurnPhase.landed);
    }
    await _finishTurn();
  }

  Future<void> _playTurn() async {
    state = state.copyWith(
      phase: TurnPhase.rolling,
      die: ref.read(dieProvider)(),
    );
    // The die tumbles for most of this time, and then lies still.
    await _wait(1250);

    final steps = state.die;
    state = state.copyWith(phase: TurnPhase.moving);
    for (var i = 0; i < steps; i++) {
      state = state.moveCurrentPlayer();
      // Leaves time to notice the START bonus.
      await _wait(state.currentPlayer.position == 0 ? 1200 : 220);
    }

    // The START bonus may have won the game; the tile cannot undo that.
    if (!state.isGoalReached) await _visitTile();
    await _finishTurn(
      // Who lets the time run out is away, and does not get another turn.
      rollsAgain: steps == GameState.bonusRoll && state.secondsLeft > 0,
    );
  }

  /// Shows how the turn ended, then starts the next one.
  Future<void> _finishTurn({bool rollsAgain = false}) async {
    state = state.copyWith(phase: TurnPhase.landed);
    await _wait(1300);

    state = state.endTurn(rollsAgain: rollsAgain);
    while (state.phase == TurnPhase.jailed) {
      await _wait(1800);
      state = state.serveJailTurn();
    }
    _startClock();
    if (state.phase == TurnPhase.ready && state.currentPlayer.isAi) {
      await _wait(700);
      await _upgradeAsAi();
      await _playTurn();
    }
  }

  /// Offers the tile the pawn has reached, or pays its rent.
  Future<void> _visitTile() async {
    final player = state.currentPlayer;
    final position = player.position;
    if (player.tile.type == TileType.jail) return _visitJail();
    if (player.tile.type == TileType.chance) return _visitChance();
    if (player.tile.type == TileType.auction) return _visitAuction();
    if (player.tile.price == null) return;

    if (state.isForSale) {
      if (!state.canBuy) {
        state = state.copyWith(event: const CityTooExpensive());
        return;
      }
      final accepted = player.isAi
          ? player.cash - state.purchasePriceOf(position) >= _aiReserve
          : await _askPlayer();
      if (accepted) state = state.buyCity();
    } else if (state.ownerOf(position) != state.currentIndex) {
      state = state.payRent();
    } else if (!player.isAi && state.canUpgrade(position)) {
      if (await _askPlayer()) state = state.upgradeCity(position);
    }
  }

  Future<void> _visitJail() async {
    final player = state.currentPlayer;
    final pays = player.isAi
        ? player.cash - GamePlayer.jailFine >= _aiReserve
        : await _askPlayer();
    state = pays ? state.payFine() : state.goToJail();
  }

  Future<void> _visitChance() async {
    final card = ref.read(chanceProvider)(state.chanceTargets);
    state = state.copyWith(chanceCard: card);
    if (!state.currentPlayer.isAi) await _askPlayer(TurnPhase.chance);

    state = state.applyChanceCard();
    if (card is! MoveToTile) return;
    state = state.copyWith(phase: TurnPhase.moving);
    // Leaves time to see where the pawn went.
    await _wait(1100);
    await _visitTile();
  }

  Future<void> _visitAuction() async {
    if (state.currentPlayer.isAi && state.currentPlayer.cities.isEmpty) return;
    state = state.openAuction();
    final end = _askPlayer(TurnPhase.auction);
    unawaited(_playAuctionAsAi());
    await end;
  }

  /// Opens a popup for the current player and waits for their answer. Without
  /// time left they pass.
  Future<bool> _askPlayer([TurnPhase phase = TurnPhase.deciding]) async {
    if (state.secondsLeft <= 0) return false;
    final decision = _decision = Completer<bool>();
    state = state.copyWith(phase: phase);
    return decision.future;
  }

  /// The AI upgrades at most one city before it rolls.
  Future<void> _upgradeAsAi() async {
    final player = state.currentPlayer;
    for (final MapEntry(key: index, value: level) in player.cities.entries) {
      if (!state.canUpgrade(index)) continue;
      final cost = boardTiles[index].group!.upgradeCost(level + 1);
      if (player.cash - cost >= _aiReserve) {
        state = state.upgradeCity(index);
        await _wait(1100);
        return;
      }
    }
  }

  /// Never completes once the page is closed, which abandons the turn.
  Future<void> _wait(int milliseconds) {
    final completer = Completer<void>();
    _timer = Timer(Duration(milliseconds: milliseconds), completer.complete);
    return completer.future;
  }
}
