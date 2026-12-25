import 'dart:math' as math;

import 'board_tile.dart';
import 'game_setup.dart';

class GamePlayer {
  const GamePlayer({
    required this.name,
    this.isAi = false,
    this.position = 0,
    this.cash = startingCash,
    this.cities = const {},
    this.jailTurns = 0,
  });

  static const startingCash = 1000;

  /// Paid every time the player reaches or passes START.
  static const startBonus = 200;

  /// Paid on JAIL to stay free.
  static const jailFine = 150;

  /// Turns a player misses when they do not pay.
  static const jailSentence = 3;

  final String name;
  final bool isAi;

  /// Index into [boardTiles].
  final int position;
  final int cash;

  /// Upgrade level of every owned city or utility, by its index in [boardTiles].
  final Map<int, int> cities;

  /// How many turns the player still misses.
  final int jailTurns;

  bool get isJailed => jailTurns > 0;

  /// Cash plus everything paid for cities and their upgrades.
  int get netWorth {
    var total = cash;
    cities.forEach((index, level) {
      final tile = boardTiles[index];
      total += tile.price!;
      for (var paid = 1; paid <= level; paid++) {
        total += tile.group!.upgradeCost(paid);
      }
    });
    return total;
  }

  BoardTile get tile => boardTiles[position];

  int citiesIn(CityGroup group) =>
      cities.keys.where((index) => boardTiles[index].group == group).length;

  GamePlayer copyWith({
    int? position,
    int? cash,
    Map<int, int>? cities,
    int? jailTurns,
  }) => GamePlayer(
    name: name,
    isAi: isAi,
    position: position ?? this.position,
    cash: cash ?? this.cash,
    cities: cities ?? this.cities,
    jailTurns: jailTurns ?? this.jailTurns,
  );
}

enum TurnPhase {
  /// Waiting for the current player to roll.
  ready,
  rolling,
  moving,

  /// Waiting for the current player to answer an offer: to buy or upgrade the
  /// tile, or to pay the jail fine.
  deciding,

  /// The current player is done; the next turn is about to start.
  landed,

  /// The current player is in jail and misses this turn.
  jailed,

  /// The game is over.
  finished,
}

/// The outcome for the people holding the phone.
enum GameResult { win, lose, draw }

/// The latest thing that happened to money or cities in this turn.
sealed class GameEvent {
  const GameEvent();
}

class StartBonusPaid extends GameEvent {
  const StartBonusPaid();
}

class CityBought extends GameEvent {
  const CityBought();
}

class CityUpgraded extends GameEvent {
  const CityUpgraded(this.tileIndex);

  final int tileIndex;
}

class JailFinePaid extends GameEvent {
  const JailFinePaid();
}

class TimeRanOut extends GameEvent {
  const TimeRanOut();
}

class SentToJail extends GameEvent {
  const SentToJail();
}

class RentPaid extends GameEvent {
  const RentPaid(this.amount, this.ownerIndex);

  final int amount;
  final int ownerIndex;
}

class GameState {
  const GameState({
    required this.setup,
    required this.players,
    this.round = 1,
    this.currentIndex = 0,
    this.die = 1,
    this.phase = TurnPhase.ready,
    this.event,
    this.secondsLeft = turnSeconds,
  });

  /// Time people have to make their choices in one turn.
  static const turnSeconds = 60;

  final GameSetup setup;
  final List<GamePlayer> players;

  /// Counts from 1; every player has one turn in a round.
  final int round;
  final int currentIndex;
  final int die;
  final TurnPhase phase;
  final GameEvent? event;

  /// Time the current player has left.
  final int secondsLeft;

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

  /// Whether the game waits for a person, so that their time runs.
  bool get isWaiting => canRoll || phase == TurnPhase.deciding;

  /// Whether a person, rather than the AI, may roll now.
  bool get canRoll => phase == TurnPhase.ready && !currentPlayer.isAi;

  /// Index of the player who owns the city, or null.
  int? ownerOf(int tileIndex) {
    final index = players.indexWhere(
      (player) => player.cities.containsKey(tileIndex),
    );
    return index < 0 ? null : index;
  }

  int levelOf(int tileIndex) {
    final owner = ownerOf(tileIndex);
    return owner == null ? 0 : players[owner].cities[tileIndex]!;
  }

  /// Rent a visitor pays now; 0 while nobody owns the city.
  int rentOf(int tileIndex) {
    final owner = ownerOf(tileIndex);
    if (owner == null) return 0;
    final group = boardTiles[tileIndex].group!;
    final level = levelOf(tileIndex);
    return level > 0
        ? group.rentAtLevel(level)
        : group.rents[players[owner].citiesIn(group) - 1];
  }

  /// Whether the current player can buy the city they are on.
  bool get canBuy {
    final price = currentPlayer.tile.price;
    return price != null &&
        ownerOf(currentPlayer.position) == null &&
        currentPlayer.cash >= price;
  }

  /// Whether the current player owns the whole group, and the city still has
  /// an upgrade left that they can pay for.
  bool canUpgrade(int tileIndex) {
    final level = currentPlayer.cities[tileIndex];
    if (level == null) return false;
    final group = boardTiles[tileIndex].group!;
    return group.isUpgradeable &&
        level < CityGroup.maxLevel &&
        currentPlayer.citiesIn(group) == group.cityCount &&
        currentPlayer.cash >= group.upgradeCost(level + 1);
  }

  GameState copyWith({
    List<GamePlayer>? players,
    int? round,
    int? currentIndex,
    int? die,
    TurnPhase? phase,
    GameEvent? event,
    int? secondsLeft,
  }) => GameState(
    setup: setup,
    players: players ?? this.players,
    round: round ?? this.round,
    currentIndex: currentIndex ?? this.currentIndex,
    die: die ?? this.die,
    phase: phase ?? this.phase,
    event: event ?? this.event,
    secondsLeft: secondsLeft ?? this.secondsLeft,
  );

  GameState _withPlayers(Map<int, GamePlayer> changed, {GameEvent? event}) =>
      copyWith(
        players: [
          for (final (index, player) in players.indexed)
            changed[index] ?? player,
        ],
        event: event,
      );

  /// Moves the current player one tile, paying the bonus on START.
  GameState moveCurrentPlayer() {
    final player = currentPlayer;
    final position = (player.position + 1) % boardTiles.length;
    final isStart = position == 0;
    return _withPlayers({
      currentIndex: player.copyWith(
        position: position,
        cash: player.cash + (isStart ? GamePlayer.startBonus : 0),
      ),
    }, event: isStart ? const StartBonusPaid() : null);
  }

  GameState buyCity() {
    if (!canBuy) return this;
    final player = currentPlayer;
    return _withPlayers({
      currentIndex: player.copyWith(
        cash: player.cash - player.tile.price!,
        cities: {...player.cities, player.position: 0},
      ),
    }, event: const CityBought());
  }

  GameState upgradeCity(int tileIndex) {
    if (!canUpgrade(tileIndex)) return this;
    final player = currentPlayer;
    final level = player.cities[tileIndex]! + 1;
    final cost = boardTiles[tileIndex].group!.upgradeCost(level);
    return _withPlayers({
      currentIndex: player.copyWith(
        cash: player.cash - cost,
        cities: {...player.cities, tileIndex: level},
      ),
    }, event: CityUpgraded(tileIndex));
  }

  /// Pays the owner of the current city. A player who is short of cash pays
  /// all they have.
  GameState payRent() {
    final player = currentPlayer;
    final owner = ownerOf(player.position);
    if (owner == null || owner == currentIndex) return this;
    final amount = math.min(rentOf(player.position), player.cash);
    return _withPlayers({
      currentIndex: player.copyWith(cash: player.cash - amount),
      owner: players[owner].copyWith(cash: players[owner].cash + amount),
    }, event: RentPaid(amount, owner));
  }

  bool get canPayFine => currentPlayer.cash >= GamePlayer.jailFine;

  GameState payFine() {
    if (!canPayFine) return goToJail();
    final player = currentPlayer;
    return _withPlayers({
      currentIndex: player.copyWith(cash: player.cash - GamePlayer.jailFine),
    }, event: const JailFinePaid());
  }

  GameState goToJail() => _withPlayers({
    currentIndex: currentPlayer.copyWith(jailTurns: GamePlayer.jailSentence),
  }, event: const SentToJail());

  /// Ends one of the turns that the current player misses in jail.
  GameState serveJailTurn() => _withPlayers({
    currentIndex: currentPlayer.copyWith(
      jailTurns: currentPlayer.jailTurns - 1,
    ),
  }).endTurn();

  /// Passes the turn on, or finishes the game when somebody has reached the
  /// goal or the last round is over.
  GameState endTurn() {
    final next = (currentIndex + 1) % players.length;
    final isRoundOver = next == 0;
    final goal = setup.netWorthGoal;
    if ((goal != null && players.any((player) => player.netWorth >= goal)) ||
        (isRoundOver && round == setup.rounds)) {
      return copyWith(phase: TurnPhase.finished);
    }
    return GameState(
      setup: setup,
      players: players,
      round: isRoundOver ? round + 1 : round,
      currentIndex: next,
      die: die,
      phase: players[next].isJailed ? TurnPhase.jailed : TurnPhase.ready,
    );
  }
}
