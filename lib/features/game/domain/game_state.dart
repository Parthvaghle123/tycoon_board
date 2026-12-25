import 'dart:math' as math;

import 'board_tile.dart';
import 'game_setup.dart';

class GamePlayer {
  const GamePlayer({
    required this.name,
    this.isAi = false,
    this.position = 0,
    this.cash = startingCash,
  });

  static const startingCash = 1000;

  final String name;
  final bool isAi;

  /// Index into [boardTiles].
  final int position;
  final int cash;

  /// Only cash for now; owned cities will count once they can be bought.
  int get netWorth => cash;

  BoardTile get tile => boardTiles[position];

  GamePlayer stepForward() => GamePlayer(
    name: name,
    isAi: isAi,
    position: (position + 1) % boardTiles.length,
    cash: cash,
  );
}

enum TurnPhase {
  /// Waiting for the current player to roll.
  ready,
  rolling,
  moving,

  /// The current player has arrived; the next turn is about to start.
  landed,

  /// The game is over.
  finished,
}

/// The outcome for the people holding the phone.
enum GameResult { win, lose, draw }

class GameState {
  const GameState({
    required this.setup,
    required this.players,
    this.round = 1,
    this.currentIndex = 0,
    this.die = 1,
    this.phase = TurnPhase.ready,
  });

  final GameSetup setup;
  final List<GamePlayer> players;

  /// Counts from 1; every player has one turn in a round.
  final int round;
  final int currentIndex;
  final int die;
  final TurnPhase phase;

  GamePlayer get currentPlayer => players[currentIndex];

  /// The richest players: one winner, or several when it is a draw.
  List<GamePlayer> get leaders {
    final best = players.map((player) => player.netWorth).reduce(math.max);
    return [
      for (final player in players)
        if (player.netWorth == best) player,
    ];
  }

  GameResult get result {
    final leaders = this.leaders;
    if (leaders.length > 1) return GameResult.draw;
    return leaders.single.isAi ? GameResult.lose : GameResult.win;
  }

  /// Whether a person, rather than the AI, may roll now.
  bool get canRoll => phase == TurnPhase.ready && !currentPlayer.isAi;

  GameState copyWith({
    List<GamePlayer>? players,
    int? round,
    int? currentIndex,
    int? die,
    TurnPhase? phase,
  }) => GameState(
    setup: setup,
    players: players ?? this.players,
    round: round ?? this.round,
    currentIndex: currentIndex ?? this.currentIndex,
    die: die ?? this.die,
    phase: phase ?? this.phase,
  );

  /// Passes the turn on, or finishes the game when the current player has
  /// reached the goal or the last round is over.
  GameState endTurn() {
    final next = (currentIndex + 1) % players.length;
    final isRoundOver = next == 0;
    if (currentPlayer.netWorth >= setup.netWorthGoal ||
        (isRoundOver && round == setup.rounds)) {
      return copyWith(phase: TurnPhase.finished);
    }
    return copyWith(
      currentIndex: next,
      round: isRoundOver ? round + 1 : round,
      phase: TurnPhase.ready,
    );
  }

  GameState moveCurrentPlayer() => copyWith(
    players: [
      for (final (index, player) in players.indexed)
        index == currentIndex ? player.stepForward() : player,
    ],
  );
}
