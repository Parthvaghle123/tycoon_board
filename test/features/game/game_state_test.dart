import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/board_tile.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

List<int> citiesOf(CityGroup group) => [
  for (final (index, tile) in boardTiles.indexed)
    if (tile.group == group) index,
];

GameState stateWith(GamePlayer first, [GamePlayer? second]) => GameState(
  setup: GameSetup(
    mode: QuickPlayMode.twoPlayers,
    rounds: null,
    netWorthGoal: 7000,
  ),
  players: [
    first,
    second ?? const GamePlayer(name: 'B'),
  ],
);

void main() {
  test('rent, START and purchases change cash and total value', () {
    List<(int, int)> values(GameState game) => [
      for (final player in game.players) (player.cash, player.netWorth),
    ];
    GameState turnOf(GameState game, int player, int position) =>
        game.copyWith(currentIndex: player).jumpTo(position);

    // Player 1 buys Harbor for $135: only the cash goes down.
    var game = turnOf(stateWith(const GamePlayer(name: 'A')), 0, 4).buyCity();
    expect(values(game), [(865, 1000), (1000, 1000)]);
    // Player 2 pays $35 rent there.
    game = turnOf(game, 1, 4).payRent();
    expect(values(game), [(900, 1035), (965, 965)]);
    // Player 1 reaches START.
    game = turnOf(game, 0, 27).moveCurrentPlayer();
    expect(values(game), [(1100, 1235), (965, 965)]);
    // Player 2 buys London, where player 1 pays $70.
    game = turnOf(game, 1, 24).buyCity();
    game = turnOf(game, 0, 24).payRent();
    expect(values(game), [(1030, 1165), (615, 1035)]);
    // "?" changes both values too.
    game = game.copyWith(chanceCard: const CashLost(120)).applyChanceCard();
    expect(values(game), [(910, 1045), (615, 1035)]);
    game = game.copyWith(chanceCard: const CashWon(110)).applyChanceCard();
    expect(values(game), [(1020, 1155), (615, 1035)]);
  });

  group('debt', () {
    GameState afterRent(int cash) => stateWith(
      // New York with three upgrades costs $800.
      GamePlayer(name: 'A', position: 27, cash: cash),
      const GamePlayer(name: 'B', cities: {27: 3}),
    ).payRent();

    test('rent is paid in full, even without the cash', () {
      final game = afterRent(301);
      expect(game.players[0].cash, -499);
      expect(game.players[1].cash, 1800);
      expect(game.endTurn().phase, TurnPhase.ready);
    });

    test(r'at -$500 the player loses and the other wins', () {
      final end = afterRent(300).endTurn(rollsAgain: true);
      expect(end.players[0].cash, -500);
      expect(end.phase, TurnPhase.finished);
      expect(end.leaders.single.name, 'B');
    });

    test('the richest of the others wins', () {
      final end = GameState(
        setup: GameSetup(
          mode: QuickPlayMode.threePlayers,
          rounds: null,
          netWorthGoal: 7000,
        ),
        players: const [
          GamePlayer(name: 'A', cash: -600),
          GamePlayer(name: 'B', cash: 900),
          GamePlayer(name: 'C', cash: 1200),
        ],
      ).endTurn();
      expect(end.phase, TurnPhase.finished);
      expect(end.leaders.single.name, 'C');
    });
  });

  group('a six', () {
    test('keeps the player on in the same round', () {
      final next = stateWith(const GamePlayer(name: 'A'))
          .copyWith(currentIndex: 1, round: 4)
          .endTurn(rollsAgain: true);
      expect(next.currentIndex, 1);
      expect(next.round, 4);
      expect(next.phase, TurnPhase.ready);
    });

    test('does not help in jail', () {
      final next = stateWith(const GamePlayer(name: 'A', jailTurns: 3))
          .endTurn(rollsAgain: true);
      expect(next.currentIndex, 1);
    });

    test('does not go on after the goal is reached', () {
      final next = stateWith(const GamePlayer(name: 'A', cash: 7000))
          .endTurn(rollsAgain: true);
      expect(next.phase, TurnPhase.finished);
    });
  });

  group('chance', () {
    GameState withCard(ChanceCard card, GamePlayer first, [GamePlayer? b]) =>
        stateWith(first, b).copyWith(chanceCard: card);

    test(r'draws all three kinds, with $100 to $150', () {
      final random = Random(1);
      final cards = [
        for (var i = 0; i < 3000; i++) ChanceCard.draw(random, const [3, 22]),
      ];
      final amounts = {
        for (final card in cards)
          if (card case CashWon(:final amount) || CashLost(:final amount))
            amount,
      };
      expect(amounts.reduce(min), 100);
      expect(amounts.reduce(max), 150);
      expect(cards.whereType<CashWon>().length, closeTo(1000, 150));
      expect(cards.whereType<CashLost>().length, closeTo(1000, 150));
      expect(
        {for (final card in cards.whereType<MoveToTile>()) card.tileIndex},
        {3, 22},
      );
    });

    test('is only about cash when there is nothing left to buy', () {
      final random = Random(1);
      for (var i = 0; i < 100; i++) {
        expect(ChanceCard.draw(random, const []), isNot(isA<MoveToTile>()));
      }
    });

    test('sends players to all 24 tiles for sale except their own', () {
      final game = stateWith(
        const GamePlayer(name: 'A', cities: {1: 0}),
        const GamePlayer(name: 'B', cities: {2: 0}),
      );
      expect(game.chanceTargets, hasLength(23));
      expect(game.chanceTargets, isNot(contains(1)));
      expect(game.chanceTargets, contains(2));
    });

    test('can lead into debt', () {
      final game = withCard(
        const CashLost(140),
        const GamePlayer(name: 'A', cash: 60),
      ).applyChanceCard();
      expect(game.players[0].cash, -80);
    });

    test('moves without the START bonus', () {
      final game = withCard(
        const MoveToTile(3),
        const GamePlayer(name: 'A', position: 7),
      ).applyChanceCard();
      expect(game.players[0].position, 3);
      expect(game.players[0].cash, 1000);
    });

    test('an upgraded city changes hands at its full value', () {
      const owner = GamePlayer(name: 'B', cities: {1: 2, 2: 0});
      const visitor = GamePlayer(name: 'A', position: 1);
      expect(stateWith(visitor, owner).canBuy, isFalse);

      final before = withCard(const MoveToTile(1), visitor, owner);
      final after = before.buyCity();
      // Rio with the upgrades for $75 and $125.
      expect(after.players[0].cash, 700);
      expect(after.players[1].cash, 1300);
      expect(after.players[0].cities, {1: 2});
      expect(after.players[1].cities, {2: 0});
      for (final player in [0, 1]) {
        expect(after.players[player].netWorth, before.players[player].netWorth);
      }
    });
  });

  test('rent depends on how many cities of the group are owned', () {
    const expected = {
      CityGroup.lime: [10, 20],
      CityGroup.blue: [15, 30, 45],
      CityGroup.maroon: [20, 40],
      CityGroup.amber: [30, 60, 90],
      CityGroup.green: [35, 70],
      CityGroup.brown: [40, 80, 120],
      CityGroup.purple: [45, 90],
      CityGroup.red: [70, 140, 280],
      CityGroup.utility: [35, 70, 105, 140],
    };
    expected.forEach((group, rents) {
      final cities = citiesOf(group);
      expect(cities, hasLength(rents.length), reason: group.name);
      for (final (index, rent) in rents.indexed) {
        final owned = cities.take(index + 1);
        final game = stateWith(
          GamePlayer(name: 'A', cities: {for (final city in owned) city: 0}),
        );
        for (final city in owned) {
          expect(game.rentOf(city), rent, reason: boardTiles[city].name);
        }
      }
    });
  });

  test('upgrades raise the rent to the maximum of the group', () {
    const expected = {
      CityGroup.lime: [75, 125, 180],
      CityGroup.blue: [145, 250, 350],
      CityGroup.maroon: [175, 315, 450],
      CityGroup.amber: [275, 465, 650],
      CityGroup.green: [230, 390, 550],
      CityGroup.brown: [295, 475, 650],
      CityGroup.purple: [295, 495, 700],
      CityGroup.red: [455, 625, 800],
    };
    expected.forEach((group, rents) {
      final cities = citiesOf(group);
      var game = stateWith(
        GamePlayer(
          name: 'A',
          cash: 5000,
          cities: {for (final city in cities) city: 0},
        ),
      );
      for (final rent in rents) {
        final before = game.players[0];
        game = game.upgradeCity(cities.first);
        // An upgrade costs the listed amount, which stays in the net worth.
        expect(game.players[0].cash, before.cash - rent);
        expect(game.players[0].netWorth, before.netWorth);
        expect(game.rentOf(cities.first), rent, reason: group.name);
      }
      expect(game.canUpgrade(cities.first), isFalse);
      expect(game.levelOf(cities.last), 0);
    });
  });

  test('upgrading needs the whole group and enough cash', () {
    expect(
      stateWith(const GamePlayer(name: 'A', cities: {1: 0})).canUpgrade(1),
      isFalse,
    );
    expect(
      stateWith(const GamePlayer(name: 'A', cities: {1: 0, 2: 0}))
          .canUpgrade(1),
      isTrue,
    );
    expect(
      stateWith(const GamePlayer(name: 'A', cash: 74, cities: {1: 0, 2: 0}))
          .canUpgrade(1),
      isFalse,
    );
  });

  test('utilities have their own prices and no upgrades', () {
    final utilities = citiesOf(CityGroup.utility);
    expect(
      {
        for (final index in utilities)
          boardTiles[index].name: boardTiles[index].price,
      },
      {'Harbor': 135, 'Railway': 180, 'Electricity': 230, 'Airport': 250},
    );
    final game = stateWith(
      GamePlayer(name: 'A', cities: {for (final index in utilities) index: 0}),
    );
    expect(game.canUpgrade(utilities.first), isFalse);
  });

  test('a player who cannot pay the fine goes to jail', () {
    final player = stateWith(
      const GamePlayer(name: 'A', position: 14, cash: 149),
    ).payFine().players[0];
    expect(player.jailTurns, 3);
    expect(player.cash, 149);
  });

  test('buying takes the price and keeps the net worth', () {
    final player = stateWith(const GamePlayer(name: 'A', position: 22))
        .buyCity()
        .players[0];
    expect(player.cash, 650);
    expect(player.cities, {22: 0});
    expect(player.netWorth, 1000);
  });

  test('a city cannot be bought without enough cash', () {
    final game = stateWith(const GamePlayer(name: 'A', position: 1, cash: 99));
    expect(game.buyCity().ownerOf(1), isNull);
  });

  test('rent moves cash to the owner, into debt if it has to', () {
    final game = stateWith(
      const GamePlayer(name: 'A', position: 24, cash: 50),
      const GamePlayer(name: 'B', cities: {24: 0}),
    ).payRent();
    expect(game.players[0].cash, -20);
    expect(game.players[1].cash, 1070);
  });

  test('reaching START pays the bonus', () {
    final player = stateWith(const GamePlayer(name: 'A', position: 27))
        .moveCurrentPlayer()
        .players[0];
    expect(player.position, 0);
    expect(player.cash, 1200);
  });
}
