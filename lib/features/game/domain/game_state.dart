import 'dart:math' as math;

import 'auction.dart';
import 'board_tile.dart';
import 'chance_card.dart';
import 'game_setup.dart';

export 'auction.dart';
export 'chance_card.dart';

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

  /// Cash at which a player has lost. Until then they can be in debt.
  static const debtLimit = -500;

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

  bool get isBankrupt => cash <= debtLimit;

  /// Cash plus everything paid for cities and their upgrades.
  int get netWorth {
    var total = cash;
    cities.forEach((index, level) => total += _valueOf(index, level));
    return total;
  }

  /// Price of a city together with its upgrades.
  static int _valueOf(int tileIndex, int level) {
    final tile = boardTiles[tileIndex];
    var value = tile.price!;
    for (var paid = 1; paid <= level; paid++) {
      value += tile.group!.upgradeCost(paid);
    }
    return value;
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

  /// Showing the current player the card they have drawn on "?".
  chance,

  /// Letting the players swap cities on AUCTION.
  auction,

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
  const CityBought({this.sellerIndex});

  /// The player who owned the city before, if any.
  final int? sellerIndex;
}

/// Cash won, or lost when [change] is negative, on "?".
class ChanceCash extends GameEvent {
  const ChanceCash(this.change);

  final int change;
}

/// "?" has sent the player to the tile they are on now.
class ChanceMove extends GameEvent {
  const ChanceMove();
}

class CityUpgraded extends GameEvent {
  const CityUpgraded(this.tileIndex);

  final int tileIndex;
}

class AuctionCancelled extends GameEvent {
  const AuctionCancelled();
}

/// The current player has swapped cities with another one.
class BoxesTraded extends GameEvent {
  const BoxesTraded(this.partnerIndex);

  final int partnerIndex;
}

/// The current player is short of cash for the city they are on.
class CityTooExpensive extends GameEvent {
  const CityTooExpensive();
}

/// The current player has rolled [GameState.bonusRoll] and rolls again.
class RollAgain extends GameEvent {
  const RollAgain();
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
    this.chanceCard,
    this.auction,
    this.secondsLeft = turnSeconds,
    this.left = const {},
  });

  /// Time people have to make their choices in one turn.
  static const turnSeconds = 60;

  /// Rolling this gives the player another turn.
  static const bonusRoll = 6;

  final GameSetup setup;
  final List<GamePlayer> players;

  /// Counts from 1; every player has one turn in a round.
  final int round;
  final int currentIndex;
  final int die;
  final TurnPhase phase;
  final GameEvent? event;

  /// The card drawn in this turn.
  final ChanceCard? chanceCard;

  /// The auction held in this turn.
  final Auction? auction;

  /// Time the current player has left.
  final int secondsLeft;

  /// Players who have left an online game.
  final Set<int> left;

  GamePlayer get currentPlayer => players[currentIndex];

  /// The only player who can do something now.
  int get activeIndex =>
      phase == TurnPhase.auction ? auction!.activeIndex : currentIndex;

  /// Whether the people holding this phone play for the player at [index].
  bool isLocal(int index) {
    final match = setup.match;
    return !players[index].isAi &&
        (match == null || match.viewerIndex == index);
  }

  /// Whether the people holding this phone may roll now.
  bool get canRollHere => canRoll && isLocal(currentIndex);

  /// The richest players who are still there and not bankrupt: one winner, or several when it
  /// is a draw. Empty when a solo player is bankrupt.
  List<GamePlayer> get leaders {
    final solvent = [
      for (final (index, player) in players.indexed)
        if (!player.isBankrupt && !left.contains(index)) player,
    ];
    if (solvent.isEmpty) return const [];
    final best = solvent.map((player) => player.netWorth).reduce(math.max);
    return [
      for (final player in solvent)
        if (player.netWorth == best) player,
    ];
  }

  GameResult get result {
    final leaders = this.leaders;
    if (leaders.isEmpty) return GameResult.lose;
    if (leaders.length > 1) return GameResult.draw;
    return isLocal(players.indexOf(leaders.single))
        ? GameResult.win
        : GameResult.lose;
  }

  /// The player whose debt has ended the game, if any.
  GamePlayer? get bankruptPlayer =>
      players.where((player) => player.isBankrupt).firstOrNull;

  /// Whether an online game is over because only one player is still there.
  bool get isDeserted => left.isNotEmpty && left.length >= players.length - 1;

  /// Whether somebody is worth enough to win the game.
  bool get isGoalReached {
    final goal = setup.netWorthGoal;
    return goal != null && players.any((player) => player.netWorth >= goal);
  }

  /// Whether the game waits for a person, so that their time runs.
  bool get isWaiting => switch (phase) {
    TurnPhase.deciding || TurnPhase.chance || TurnPhase.auction => true,
    _ => canRoll,
  };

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

  /// What a city costs now: its price, plus the upgrades its owner has paid.
  int purchasePriceOf(int tileIndex) =>
      GamePlayer._valueOf(tileIndex, levelOf(tileIndex));

  /// Whether the city the current player is on is for sale to them. A city of
  /// another player is, but only when "?" has sent them there.
  bool get isForSale {
    final position = currentPlayer.position;
    if (currentPlayer.tile.price == null) return false;
    final owner = ownerOf(position);
    if (owner == null) return true;
    final card = chanceCard;
    return owner != currentIndex &&
        card is MoveToTile &&
        card.tileIndex == position;
  }

  bool get canBuy =>
      isForSale &&
      currentPlayer.cash >= purchasePriceOf(currentPlayer.position);

  /// Tiles that "?" can send the current player to: all they could buy.
  List<int> get chanceTargets => [
    for (final (index, tile) in boardTiles.indexed)
      if (tile.price != null && !currentPlayer.cities.containsKey(index)) index,
  ];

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
    ChanceCard? chanceCard,
    Auction? auction,
    int? secondsLeft,
    Set<int>? left,
  }) => GameState(
    setup: setup,
    players: players ?? this.players,
    round: round ?? this.round,
    currentIndex: currentIndex ?? this.currentIndex,
    die: die ?? this.die,
    phase: phase ?? this.phase,
    event: event ?? this.event,
    chanceCard: chanceCard ?? this.chanceCard,
    auction: auction ?? this.auction,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    left: left ?? this.left,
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

  /// Buys the current city. When another player owns it, they get the money
  /// and the city keeps its upgrades.
  GameState buyCity() {
    if (!canBuy) return this;
    final player = currentPlayer;
    final position = player.position;
    final price = purchasePriceOf(position);
    final seller = ownerOf(position);
    final changed = {
      currentIndex: player.copyWith(
        cash: player.cash - price,
        cities: {...player.cities, position: levelOf(position)},
      ),
    };
    if (seller != null) {
      changed[seller] = players[seller].copyWith(
        cash: players[seller].cash + price,
        cities: {...players[seller].cities}..remove(position),
      );
    }
    return _withPlayers(changed, event: CityBought(sellerIndex: seller));
  }

  /// Puts the current player on a tile without walking there.
  GameState jumpTo(int tileIndex) =>
      _withPlayers({currentIndex: currentPlayer.copyWith(position: tileIndex)});

  /// Does what the drawn card says. Moving goes straight to the tile, without
  /// the START bonus.
  GameState applyChanceCard() {
    return switch (chanceCard) {
      null => this,
      CashWon(:final amount) => _changeCashByChance(amount),
      CashLost(:final amount) => _changeCashByChance(-amount),
      MoveToTile(:final tileIndex) => jumpTo(
        tileIndex,
      ).copyWith(event: const ChanceMove()),
    };
  }

  GameState _changeCashByChance(int change) => _withPlayers({
    currentIndex: currentPlayer.copyWith(cash: currentPlayer.cash + change),
  }, event: ChanceCash(change));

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

  /// Pays the owner of the current city in full, which can lead into debt.
  GameState payRent() {
    final player = currentPlayer;
    final owner = ownerOf(player.position);
    if (owner == null || owner == currentIndex) return this;
    final amount = rentOf(player.position);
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

  /// Passes the turn on, or finishes the game when somebody is bankrupt or has
  /// reached the goal, or the last round is over. With [rollsAgain] the current player has
  /// another turn in the same round, unless they are in jail.
  GameState endTurn({bool rollsAgain = false}) {
    final staysOn = rollsAgain && !currentPlayer.isJailed;
    final next = staysOn ? currentIndex : (currentIndex + 1) % players.length;
    final isRoundOver = !staysOn && next == 0;
    if (bankruptPlayer != null ||
        isGoalReached ||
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
      event: staysOn ? const RollAgain() : null,
      left: left,
    );
  }
}
