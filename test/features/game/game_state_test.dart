import 'package:flutter_test/flutter_test.dart';
import 'package:tycoon_board/features/game/domain/board_tile.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

List<int> citiesOf(CityGroup group) => [
  for (final (index, tile) in boardTiles.indexed)
    if (tile.group == group) index,
];

GameState stateWith(GamePlayer first, [GamePlayer? second]) => GameState(
  setup: (mode: QuickPlayMode.twoPlayers, rounds: null, netWorthGoal: 7000),
  players: [
    first,
    second ?? const GamePlayer(name: 'B'),
  ],
);

void main() {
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

  test('rent moves cash to the owner, at most what the visitor has', () {
    final game = stateWith(
      const GamePlayer(name: 'A', position: 24, cash: 50),
      const GamePlayer(name: 'B', cities: {24: 0}),
    ).payRent();
    expect(game.players[0].cash, 0);
    expect(game.players[1].cash, 1050);
  });

  test('reaching START pays the bonus', () {
    final player = stateWith(const GamePlayer(name: 'A', position: 27))
        .moveCurrentPlayer()
        .players[0];
    expect(player.position, 0);
    expect(player.cash, 1200);
  });
}
