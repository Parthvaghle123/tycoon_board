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

final gameControllerProvider = NotifierProvider.autoDispose
    .family<GameController, GameState, GameSetup>(GameController.new);

/// Runs one game: whose turn it is, the die and the pawns' positions.
class GameController extends Notifier<GameState> {
  GameController(this.setup);

  final GameSetup setup;
  Timer? _timer;
  Completer<bool>? _decision;

  /// Cash the AI keeps when it buys or upgrades.
  static const _aiReserve = 150;

  @override
  GameState build() {
    ref.onDispose(() => _timer?.cancel());
    final mode = setup.mode;
    return GameState(
      setup: setup,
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

  /// Answers the offer to buy or upgrade the current city.
  void decide({required bool accept}) {
    final decision = _decision;
    _decision = null;
    decision?.complete(accept);
  }

  /// Upgrades one of the current player's cities before they roll.
  void upgrade(int tileIndex) {
    if (state.canRoll) state = state.upgradeCity(tileIndex);
  }

  Future<void> _playTurn() async {
    final rollDie = ref.read(dieProvider);

    state = state.copyWith(phase: TurnPhase.rolling);
    for (var i = 0; i < 8; i++) {
      state = state.copyWith(die: rollDie());
      await _wait(80);
    }
    await _wait(350);

    final steps = state.die;
    state = state.copyWith(phase: TurnPhase.moving);
    for (var i = 0; i < steps; i++) {
      state = state.moveCurrentPlayer();
      // Leaves time to notice the START bonus.
      await _wait(state.currentPlayer.position == 0 ? 1200 : 220);
    }

    await _visitTile();
    state = state.copyWith(phase: TurnPhase.landed);
    await _wait(1300);

    state = state.endTurn();
    if (state.phase == TurnPhase.ready && state.currentPlayer.isAi) {
      await _wait(700);
      await _upgradeAsAi();
      await _playTurn();
    }
  }

  /// Offers the city the pawn has reached, or pays its rent.
  Future<void> _visitTile() async {
    final player = state.currentPlayer;
    final position = player.position;
    final price = player.tile.price;
    if (price == null) return;

    final owner = state.ownerOf(position);
    if (owner == null) {
      // People also see the offer when they are short of cash.
      final accepted = player.isAi
          ? player.cash - price >= _aiReserve
          : await _askPlayer();
      if (accepted) state = state.buyCity();
    } else if (owner != state.currentIndex) {
      state = state.payRent();
    } else if (!player.isAi && state.canUpgrade(position)) {
      if (await _askPlayer()) state = state.upgradeCity(position);
    }
  }

  Future<bool> _askPlayer() {
    final decision = _decision = Completer<bool>();
    state = state.copyWith(phase: TurnPhase.deciding);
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
