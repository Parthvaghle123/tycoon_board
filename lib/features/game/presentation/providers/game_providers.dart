import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../quick_play/domain/quick_play_mode.dart';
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
                GamePlayer(name: 'Player $i'),
            ],
    );
  }

  void roll() {
    if (state.canRoll) unawaited(_playTurn());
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
      await _wait(220);
    }

    state = state.copyWith(phase: TurnPhase.landed);
    await _wait(1100);

    state = state.endTurn();
    if (state.phase == TurnPhase.ready && state.currentPlayer.isAi) {
      await _wait(700);
      await _playTurn();
    }
  }

  /// Never completes once the page is closed, which abandons the turn.
  Future<void> _wait(int milliseconds) {
    final completer = Completer<void>();
    _timer = Timer(Duration(milliseconds: milliseconds), completer.complete);
    return completer.future;
  }
}
