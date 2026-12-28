import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/audio/game_sounds.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/board_tile.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/game/presentation/widgets/auction_dialog.dart';
import 'package:tycoon_board/features/game/presentation/widgets/board_tile_view.dart';
import 'package:tycoon_board/features/game/presentation/widgets/chance_dialog.dart';
import 'package:tycoon_board/features/game/presentation/widgets/city_dialogs.dart';
import 'package:tycoon_board/features/game/presentation/widgets/game_board.dart';
import 'package:tycoon_board/features/game/presentation/widgets/jail_dialog.dart';
import 'package:tycoon_board/features/game/presentation/widgets/player_panel.dart';
import 'package:tycoon_board/features/game/presentation/widgets/start_bonus_badge.dart';
import 'package:tycoon_board/features/game/presentation/widgets/turn_clock.dart';
import 'package:tycoon_board/features/game/presentation/widgets/upgrade_badge.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// Opens a game in which the die always shows [die]. A die has no 7, but it
/// leads to the "?" corner, where [chance] is drawn.
Future<GameState Function()> openGame(
  WidgetTester tester,
  QuickPlayMode mode, {
  int die = 7,
  ChanceCard chance = const CashWon(100),
  int? rounds = 20,
  int? cash,
}) async {
  final setup = GameSetup(
    mode: mode,
    rounds: rounds,
    netWorthGoal: mode == QuickPlayMode.onePlayer ? null : 3000,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dieProvider.overrideWithValue(() => die),
        chanceProvider.overrideWithValue((_) => chance),
        if (cash != null)
          gameControllerProvider.overrideWith2(
            (setup) => _GameWithCash(setup, cash),
          ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: GamePage(setup: setup),
      ),
    ),
  );
  await tester.pump();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(GamePage)),
  );
  return () => container.read(gameControllerProvider(setup));
}

/// Starts with the given players.
class _GameWithPlayers extends GameController {
  _GameWithPlayers(super.setup, this.players);

  final List<GamePlayer> players;

  @override
  GameState build() => super.build().copyWith(players: players);
}

/// Gives every player [cash] to start with.
class _GameWithCash extends GameController {
  _GameWithCash(super.setup, this.cash);

  final int cash;

  @override
  GameState build() {
    final game = super.build();
    return game.copyWith(
      players: [for (final player in game.players) player.copyWith(cash: cash)],
    );
  }
}

/// Lets game time pass in small steps, so each timer can start the next one.
Future<void> passTime(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

/// Centres of START, "?", JAIL and AUCTION on the screen.
List<Offset> cornersOf(WidgetTester tester) => [
  for (final index in const [0, 7, 14, 21])
    tester.getCenter(find.byType(BoardTileView).at(index)),
];

/// Rolls a seven and, when that leads to "?", confirms the card.
Future<void> rollSeven(WidgetTester tester) async {
  await tester.tap(find.text('Roll'));
  await passTime(tester, const Duration(seconds: 3));
  if (find.byType(ChanceDialog).evaluate().isNotEmpty) {
    await tester.tap(find.text('Collect'));
  }
  await passTime(tester, const Duration(seconds: 2));
}

void main() {
  test('the board has 28 tiles with a corner on every seventh', () {
    expect(boardTiles, hasLength(28));
    for (final (index, tile) in boardTiles.indexed) {
      expect(tile.type.isCorner, index % 7 == 0, reason: tile.name);
    }
  });

  group('upgrade icons', () {
    Future<GameState Function()> open(
      WidgetTester tester,
      List<GamePlayer> players,
    ) async {
      final setup = GameSetup(
        mode: QuickPlayMode.twoPlayers,
        rounds: 20,
        netWorthGoal: 7000,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dieProvider.overrideWithValue(() => 1),
            gameControllerProvider.overrideWith2(
              (setup) => _GameWithPlayers(setup, players),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: GamePage(setup: setup),
          ),
        ),
      );
      await passTime(tester, const Duration(milliseconds: 1500));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GamePage)),
      );
      return () => container.read(gameControllerProvider(setup));
    }

    Finder badge(int index) => find.byKey(ValueKey('upgrade-$index'));

    testWidgets('are on the cities that can be upgraded, and open them', (
      tester,
    ) async {
      final game = await open(tester, const [
        // A whole group, and one city of another group.
        GamePlayer(name: 'Player 1', cities: {1: 0, 2: 3, 3: 0}),
        GamePlayer(name: 'Player 2', cities: {8: 0}),
      ]);
      expect(find.byType(UpgradeBadge), findsOneWidget);
      await tester.tap(badge(1));
      await passTime(tester, const Duration(milliseconds: 500));
      await tester.tap(find.textContaining('Upgrade \$'));
      await passTime(tester, const Duration(milliseconds: 500));
      expect(game().levelOf(1), 1);
    });

    testWidgets('are missing without the cash', (tester) async {
      await open(tester, const [
        GamePlayer(name: 'Player 1', cash: 10, cities: {1: 0, 2: 0}),
        GamePlayer(name: 'Player 2'),
      ]);
      expect(find.byType(UpgradeBadge), findsNothing);
    });

    testWidgets('are only there in the turn of the owner', (tester) async {
      await open(tester, const [
        GamePlayer(name: 'Player 1'),
        GamePlayer(name: 'Player 2', cities: {1: 0, 2: 0}),
      ]);
      expect(find.byType(UpgradeBadge), findsNothing);
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 4));
      expect(find.byType(UpgradeBadge), findsNWidgets(2));
    });
  });

  testWidgets('tiles are placed clockwise from the bottom left', (
    tester,
  ) async {
    await openGame(tester, QuickPlayMode.twoPlayers);
    // The board swings into place.
    await passTime(tester, const Duration(milliseconds: 1500));
    final [start, chance, jail, auction] = cornersOf(tester);

    expect(start.dy, closeTo(auction.dy, 0.1));
    expect(chance.dy, closeTo(jail.dy, 0.1));
    expect(start.dy, greaterThan(chance.dy));
    expect(auction.dx, greaterThan(start.dx));
    // The far side looks smaller.
    expect(jail.dx - chance.dx, lessThan(auction.dx - start.dx));
  });

  group('the board', () {
    testWidgets('spins on after a fling, then stops', (tester) async {
      await openGame(tester, QuickPlayMode.twoPlayers);
      await passTime(tester, const Duration(milliseconds: 1500));
      await tester.fling(find.byType(GameBoard), const Offset(-60, 0), 600);
      await tester.pump();
      final released = cornersOf(tester)[0];
      await passTime(tester, const Duration(seconds: 4));
      final rested = cornersOf(tester)[0];
      expect((rested - released).distance, greaterThan(20));
      await passTime(tester, const Duration(seconds: 1));
      expect(cornersOf(tester)[0], rested);
    });

    testWidgets('turns all the way round, with readable tiles', (tester) async {
      await openGame(tester, QuickPlayMode.twoPlayers);
      await passTime(tester, const Duration(milliseconds: 1500));
      final [_, chance, jail, _] = cornersOf(tester);
      expect(find.byTooltip('Reset view'), findsNothing);

      // Half a turn, without a fling at the end.
      final size = tester.getSize(find.byType(GameBoard)).width;
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(GameBoard)),
      );
      await finger.moveBy(const Offset(-kTouchSlop, 0));
      await finger.moveBy(Offset(-size * math.pi / 2.4, 0));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await passTime(tester, const Duration(seconds: 1));
      final [turnedStart, _, _, turnedAuction] = cornersOf(tester);
      expect((turnedAuction - chance).distance, lessThan(size * 0.12));
      expect((turnedStart - jail).distance, lessThan(size * 0.12));

      // The top of a tile is still its upper side.
      expect(
        tester.getCenter(find.text(r'$350').first).dy,
        lessThan(tester.getCenter(find.text('HONG\nKONG')).dy),
      );
      await tester.tap(find.text('RIO'));
      await passTime(tester, const Duration(milliseconds: 500));
      expect(find.byType(CityDetailsDialog), findsOneWidget);
      expect(find.text('Rio'), findsWidgets);
      await tester.tap(find.byTooltip('Close'));
      await passTime(tester, const Duration(milliseconds: 500));

      await tester.tap(find.byTooltip('Reset view'));
      await passTime(tester, const Duration(seconds: 1));
      expect((cornersOf(tester)[1] - chance).distance, lessThan(1));
      expect(find.byTooltip('Reset view'), findsNothing);
    });

    for (final screen in const [Size(400, 860), Size(320, 480)]) {
      testWidgets('zooms with two fingers at $screen', (tester) async {
        tester.view
          ..physicalSize = screen
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await openGame(tester, QuickPlayMode.twoPlayers);
        await passTime(tester, const Duration(milliseconds: 1500));
        final board = tester.getRect(find.byType(GameBoard));
        final before = cornersOf(tester);
        double width() => cornersOf(tester)[3].dx - cornersOf(tester)[0].dx;
        final usual = width();

        Future<void> pinch(double from, double to) async {
          final a = await tester.startGesture(board.center - Offset(0, from));
          final b = await tester.startGesture(board.center + Offset(0, from));
          for (var i = 1; i <= 10; i++) {
            final step = Offset(0, (to - from) / 10);
            await a.moveBy(-step);
            await b.moveBy(step);
            await tester.pump(const Duration(milliseconds: 16));
          }
          await a.up();
          await b.up();
          await passTime(tester, const Duration(seconds: 1));
        }

        await pinch(40, 80);
        expect(width(), closeTo(usual * 2, usual * 0.1));
        expect(tester.getRect(find.byType(GameBoard)), board);
        expect(find.byType(CityDetailsDialog), findsNothing);

        // One finger now moves the board, no further than its edge.
        final zoomed = width();
        final start = cornersOf(tester)[0];
        await tester.dragFrom(board.center, const Offset(60, -30));
        await tester.pump();
        expect(width(), closeTo(zoomed, 0.1));
        expect(cornersOf(tester)[0].dx, greaterThan(start.dx + 30));
        await tester.dragFrom(board.center, const Offset(2000, 0));
        await tester.pump();
        expect(cornersOf(tester)[0].dx, lessThan(board.center.dx));

        await tester.tap(find.byTooltip('Reset view'));
        await passTime(tester, const Duration(seconds: 1));
        for (final (index, corner) in cornersOf(tester).indexed) {
          expect((corner - before[index]).distance, lessThan(1));
        }
        expect(find.byTooltip('Reset view'), findsNothing);

        await pinch(100, 80);
        expect(width(), closeTo(usual * 0.8, usual * 0.05));
      });
    }

    testWidgets('tilts, also where the page can scroll', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 480)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openGame(tester, QuickPlayMode.twoPlayers);
      await passTime(tester, const Duration(milliseconds: 1500));
      double depth() => cornersOf(tester)[0].dy - cornersOf(tester)[1].dy;
      final before = depth();
      final top = tester.getTopLeft(find.byType(GameBoard));
      await tester.dragFrom(
        tester.getCenter(find.byType(GameBoard)),
        const Offset(0, -80),
      );
      await tester.pump();
      expect(depth(), lessThan(before * 0.9));
      expect(tester.getTopLeft(find.byType(GameBoard)), top);
    });
  });

  testWidgets('rolling moves the pawn and passes the turn', (tester) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers);
    expect(find.byType(PlayerPanel), findsNWidgets(2));

    await tester.tap(find.text('Roll'));
    await tester.pump();
    expect(game().phase, TurnPhase.rolling);

    // A second tap during the turn must not roll again.
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 3));
    await tester.tap(find.text('Collect'));
    await passTime(tester, const Duration(seconds: 2));

    expect(game().players[0].tile.name, 'Chance');
    expect(game().players[1].position, 0);
    expect(game().currentIndex, 1);
    expect(find.text("Player 2's turn"), findsOneWidget);
  });

  testWidgets('the robot takes its turn by itself', (tester) async {
    final game = await openGame(tester, QuickPlayMode.ai);
    await rollSeven(tester);
    await passTime(tester, const Duration(seconds: 5));

    // The robot gets its card without a popup.
    expect(find.byType(ChanceDialog), findsNothing);
    expect(game().players[0].position, 7);
    expect(game().players[1].position, 7);
    expect(game().players[1].cash, 1100);
    expect(game().canRoll, isTrue);
    expect(find.text('Your turn'), findsOneWidget);
  });

  testWidgets('a six gives the player another turn, past START too', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 6);
    for (var turn = 0; turn < 5; turn++) {
      expect(game().currentIndex, 0);
      expect(game().canRoll, isTrue);
      expect(
        find.text('Rolled a 6! Roll again'),
        turn == 0 ? findsNothing : findsOneWidget,
      );
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 4));
      if (find.text('Pass').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pass'));
      }
      await passTime(tester, const Duration(seconds: 2));
    }
    expect(game().players[0].position, 30 % 28);
    expect(game().round, 1);
    expect(game().secondsLeft, GameState.turnSeconds);
    expect(
      game().players[0].cash,
      GamePlayer.startingCash + GamePlayer.startBonus,
    );
  });

  testWidgets('asks before leaving, even in the middle of a turn', (
    tester,
  ) async {
    await openGame(tester, QuickPlayMode.twoPlayers);
    await tester.tap(find.text('Roll'));
    await tester.pump();
    await tester.tap(find.byTooltip('Leave game'));
    await passTime(tester, const Duration(milliseconds: 500));
    expect(find.text('Leave game?'), findsOneWidget);

    await tester.tap(find.text('Keep Playing'));
    await passTime(tester, const Duration(milliseconds: 500));
    expect(find.byType(GamePage), findsOneWidget);
  });

  testWidgets('landing on a city offers it: pass, buy, then pay rent', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 1);
    Future<void> roll() async {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 2));
    }

    await roll();
    expect(find.byType(CityOfferDialog), findsOneWidget);
    await tester.tap(find.text('Pass'));
    await passTime(tester, const Duration(seconds: 2));
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(game().ownerOf(1), isNull);
    expect(game().players[0].cash, 1000);

    // Player 2 buys Rio, then player 1 buys Delhi, where player 2 pays rent.
    for (var turn = 0; turn < 2; turn++) {
      await roll();
      await tester.tap(find.text('Buy'));
      await passTime(tester, const Duration(seconds: 2));
    }
    expect(game().ownerOf(1), 1);
    expect(game().ownerOf(2), 0);
    expect(game().players[0].cash, 900);

    await roll();
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(find.text(r'Paid $10 rent to Player 1'), findsOneWidget);
    expect(game().players[0].cash, 910);
    expect(game().players[1].cash, 890);
    await passTime(tester, const Duration(seconds: 2));
  });

  testWidgets('a six is no use to a player whose time runs out', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 6);
    await tester.tap(find.text('Roll'));
    for (var i = 0; i < 65; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await passTime(tester, const Duration(seconds: 3));
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(game().currentIndex, 1);

    // The die still shows 6, but player 2 has not rolled.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await passTime(tester, const Duration(seconds: 2));
    expect(game().currentIndex, 0);
  });

  testWidgets('a city that is too expensive is not offered', (tester) async {
    final game = await openGame(
      tester,
      QuickPlayMode.twoPlayers,
      die: 1,
      cash: 99,
    );
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 1500));
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(find.text('Not enough cash for Rio'), findsOneWidget);
    await passTime(tester, const Duration(milliseconds: 1500));
    expect(game().currentIndex, 1);
    expect(game().players[0].cash, 99);
  });

  testWidgets('"?" does not offer a city that is too expensive', (
    tester,
  ) async {
    final game = await openGame(
      tester,
      QuickPlayMode.twoPlayers,
      chance: const MoveToTile(22),
      cash: 300,
    );
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 3));
    expect(find.textContaining('costs more than you have'), findsOneWidget);
    await tester.tap(find.text('Go'));
    await passTime(tester, const Duration(seconds: 3));
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(game().players[0].position, 22);
    expect(game().currentIndex, 1);
  });

  testWidgets('winning cash on "?" can reach the goal', (tester) async {
    await openGame(tester, QuickPlayMode.twoPlayers, cash: 2900);
    await rollSeven(tester);
    expect(find.text('Player 1 wins!'), findsOneWidget);
    expect(find.text(r'Reached the $3,000 goal'), findsOneWidget);
    expect(find.text('Winner'), findsOneWidget);
    expect(find.text('Lost'), findsOneWidget);
  });

  testWidgets('the START bonus wins before the tile is visited', (
    tester,
  ) async {
    // One lap and a step, which leads to Rio.
    await openGame(tester, QuickPlayMode.twoPlayers, die: 29, cash: 2850);
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 11));
    expect(find.byType(CityOfferDialog), findsNothing);
    expect(find.text('Player 1 wins!'), findsOneWidget);
  });

  testWidgets('the cards show cash and total value', (tester) async {
    await openGame(tester, QuickPlayMode.twoPlayers, die: 3);
    expect(find.text(r'/ $1,000'), findsNWidgets(2));
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 2500));
    await tester.tap(find.text('Buy'));
    await passTime(tester, const Duration(seconds: 2));
    expect(find.text(r'$870'), findsOneWidget);
    expect(find.text(r'/ $1,000'), findsNWidgets(2));

    // Player 2 pays $15 rent on Bangkok.
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 2));
    expect(find.text(r'$885'), findsOneWidget);
    expect(find.text(r'/ $1,015'), findsOneWidget);
    expect(find.text(r'$985'), findsOneWidget);
    expect(find.text(r'/ $985'), findsOneWidget);
    await passTime(tester, const Duration(seconds: 2));
  });

  testWidgets('players can go on in debt', (tester) async {
    final game = await openGame(
      tester,
      QuickPlayMode.twoPlayers,
      chance: const CashLost(130),
      cash: 100,
    );
    // Both lose $130, and play on in debt.
    for (var turn = 0; turn < 2; turn++) {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 3));
      await tester.tap(find.text('Pay'));
      await passTime(tester, const Duration(seconds: 2));
    }
    expect(game().players[0].cash, -30);
    expect(find.text(r'-$30'), findsNWidgets(2));
    expect(game().canRoll, isTrue);
  });

  testWidgets('falling to -\$500 ends the game', (tester) async {
    await openGame(
      tester,
      QuickPlayMode.twoPlayers,
      chance: const CashLost(150),
      cash: -350,
    );
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 3));
    await tester.tap(find.text('Pay'));
    await passTime(tester, const Duration(seconds: 2));
    expect(find.text('Player 2 wins!'), findsOneWidget);
    expect(find.text(r"Player 1's cash fell to -$500"), findsOneWidget);
  });

  testWidgets(r'completing a lap pays $200 and shows it', (tester) async {
    // The seventh four of a player reaches START.
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 4);
    for (var turn = 0; turn < 13; turn++) {
      expect(find.byType(StartBonusBadge), findsNothing);
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(milliseconds: 2200));
      if (turn == 12) break;
      if (find.text('Pass').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pass'));
      }
      await passTime(tester, const Duration(seconds: 2));
    }
    expect(game().players[0].position, 0);
    expect(game().players[0].cash, 1200);
    expect(find.byType(StartBonusBadge), findsOneWidget);
    expect(find.text(r'+$200'), findsOneWidget);

    await passTime(tester, const Duration(seconds: 3));
    expect(find.byType(StartBonusBadge), findsNothing);
  });

  testWidgets('the START bonus counts up on the card of the player', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 4);
    int shownCash() =>
        tester.widget<PlayerPanel>(find.byType(PlayerPanel).first).player.cash;

    for (var turn = 0; turn < 12; turn++) {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(milliseconds: 2200));
      if (find.text('Pass').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pass'));
      }
      await passTime(tester, const Duration(seconds: 2));
    }
    await tester.tap(find.text('Roll'));
    while (game().players[0].position != 0) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final before = game().players[0].cash - GamePlayer.startBonus;
    await tester.pump();
    expect(shownCash(), before);

    await passTime(tester, const Duration(milliseconds: 900));
    expect(shownCash(), greaterThan(before));
    expect(shownCash(), lessThan(before + GamePlayer.startBonus));

    await passTime(tester, const Duration(milliseconds: 500));
    expect(shownCash(), before + GamePlayer.startBonus);
  });

  group('jail', () {
    /// Rolls until player 1 is on JAIL; player 2 is one roll behind.
    Future<GameState Function()> openAtJail(WidgetTester tester) async {
      final game = await openGame(tester, QuickPlayMode.twoPlayers);
      await rollSeven(tester);
      await rollSeven(tester);
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 3));
      expect(find.byType(JailDialog), findsOneWidget);
      return game;
    }

    testWidgets('paying keeps the player free', (tester) async {
      final game = await openAtJail(tester);
      await tester.tap(find.text('Buy'));
      await passTime(tester, const Duration(seconds: 2));
      expect(game().players[0].cash, 950);
      expect(game().players[0].isJailed, isFalse);
      expect(game().currentIndex, 1);
    });

    testWidgets('passing costs three turns', (tester) async {
      final game = await openAtJail(tester);
      await tester.tap(find.text('Pass'));
      await passTime(tester, const Duration(seconds: 2));
      expect(game().players[0].cash, 1100);

      // Player 2 has three turns in a row, on 14, 21 (an auction) and START.
      for (var missed = 0; missed < 3; missed++) {
        expect(game().players[0].jailTurns, 3 - missed);
        expect(game().currentIndex, 1);
        await tester.tap(find.text('Roll'));
        await passTime(tester, const Duration(seconds: 3));
        if (missed == 0) await tester.tap(find.text('Buy'));
        if (missed == 1) await tester.tap(find.text('Cancel Auction'));
        await passTime(tester, const Duration(seconds: 5));
      }
      expect(game().players[0].isJailed, isFalse);

      // Player 1 is still on JAIL, and may roll after player 2's next turn.
      expect(game().currentIndex, 1);
      await rollSeven(tester);
      expect(game().currentIndex, 0);
      expect(game().canRoll, isTrue);
      expect(game().players[0].position, 14);
    });
  });

  group('chance', () {
    Future<void> land(WidgetTester tester) async {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 3));
      expect(find.byType(ChanceDialog), findsOneWidget);
    }

    testWidgets('can take cash', (tester) async {
      final game = await openGame(
        tester,
        QuickPlayMode.twoPlayers,
        chance: const CashLost(130),
      );
      await land(tester);
      expect(find.text(r'You lose $130!'), findsOneWidget);
      expect(game().players[0].cash, 1000);
      await tester.tap(find.text('Pay'));
      await passTime(tester, const Duration(milliseconds: 500));
      expect(game().players[0].cash, 870);
      expect(find.text(r'Chance: lost $130'), findsOneWidget);
      await passTime(tester, const Duration(seconds: 2));
      expect(game().currentIndex, 1);
    });

    testWidgets('sells a free city, and then charges visitors rent', (
      tester,
    ) async {
      final game = await openGame(
        tester,
        QuickPlayMode.twoPlayers,
        chance: const MoveToTile(22),
      );
      await land(tester);
      expect(find.text('Go to Paris!'), findsOneWidget);
      expect(find.text('You move there and can buy it.'), findsOneWidget);
      await tester.tap(find.text('Go'));
      await passTime(tester, const Duration(seconds: 2));
      await tester.tap(find.text('Buy'));
      await passTime(tester, const Duration(seconds: 2));
      expect(game().ownerOf(22), 0);
      expect(game().players[0].cash, 650);

      await land(tester);
      expect(
        find.text('You move there and pay rent to Player 1.'),
        findsOneWidget,
      );
      expect(find.text('Rent'), findsOneWidget);
      final rent = game().rentOf(22);
      await tester.tap(find.text('Go'));
      await passTime(tester, const Duration(milliseconds: 1500));
      expect(find.byType(CityOfferDialog), findsNothing);
      expect(find.text('Paid \$$rent rent to Player 1'), findsOneWidget);
      expect(game().ownerOf(22), 0);
      expect(game().players[0].cash, 650 + rent);
      expect(game().players[1].cash, 1000 - rent);
    });

    testWidgets('is applied without an offer when the time runs out', (
      tester,
    ) async {
      final game = await openGame(
        tester,
        QuickPlayMode.twoPlayers,
        chance: const MoveToTile(22),
      );
      await land(tester);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await passTime(tester, const Duration(seconds: 3));
      expect(find.byType(ChanceDialog), findsNothing);
      expect(find.byType(CityOfferDialog), findsNothing);
      expect(game().players[0].position, 22);
      expect(game().ownerOf(22), isNull);
      expect(game().currentIndex, 1);
      expect(game().canRoll, isTrue);
    });

    testWidgets('makes the robot pay rent to a person', (tester) async {
      final game = await openGame(
        tester,
        QuickPlayMode.ai,
        chance: const MoveToTile(22),
      );
      await land(tester);
      await tester.tap(find.text('Go'));
      await passTime(tester, const Duration(seconds: 2));
      await tester.tap(find.text('Buy'));
      await passTime(tester, const Duration(seconds: 8));
      final rent = game().rentOf(22);
      expect(game().ownerOf(22), 0);
      expect(game().players[0].cash, 650 + rent);
      expect(game().players[1].cash, 1000 - rent);
      expect(game().canRoll, isTrue);
    });

    testWidgets('fits a small screen with large text', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openGame(
        tester,
        QuickPlayMode.twoPlayers,
        chance: const MoveToTile(18),
      );
      await tester.ensureVisible(find.text('Roll'));
      await land(tester);
      await tester.ensureVisible(find.text('Go'));
    });
  });

  group('turn time', () {
    Future<void> passSeconds(WidgetTester tester, int seconds) async {
      for (var i = 0; i < seconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('the next player is up when nobody rolls', (tester) async {
      final game = await openGame(tester, QuickPlayMode.twoPlayers);
      expect(find.text('60s'), findsNWidgets(2));

      await passSeconds(tester, 59);
      expect(find.text('1s'), findsOneWidget);
      expect(game().currentIndex, 0);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Time's up!"), findsOneWidget);
      expect(game().canRoll, isFalse);

      await passTime(tester, const Duration(milliseconds: 1400));
      expect(game().currentIndex, 1);
      expect(game().secondsLeft, GameState.turnSeconds);
      expect(game().canRoll, isTrue);
    });

    testWidgets('an open offer is passed and closed', (tester) async {
      final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 1);
      await passSeconds(tester, 20);
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 2));
      expect(find.byType(CityOfferDialog), findsOneWidget);
      expect(find.byType(TurnClock), findsOneWidget);
      // The time before the roll counts.
      expect(game().secondsLeft, lessThanOrEqualTo(40));

      await passSeconds(tester, 40);
      await passTime(tester, const Duration(milliseconds: 1500));
      expect(find.byType(CityOfferDialog), findsNothing);
      expect(game().ownerOf(1), isNull);
      expect(game().currentIndex, 1);
      expect(game().canRoll, isTrue);
    });
  });

  testWidgets('a city can be inspected by tapping it', (tester) async {
    await openGame(tester, QuickPlayMode.twoPlayers);
    await tester.tap(find.text('PARIS'));
    await passTime(tester, const Duration(milliseconds: 500));
    expect(find.text('For sale'), findsOneWidget);
    for (final rent in [r'$45', r'$90', r'$700']) {
      expect(find.text(rent), findsOneWidget);
    }
  });

  testWidgets('everyone starts with \$1,000 and the setup is shown', (
    tester,
  ) async {
    await openGame(tester, QuickPlayMode.fourPlayers);
    expect(find.text(r'$1,000'), findsNWidgets(4));
    expect(find.text('1 / 20'), findsOneWidget);
    expect(find.text(r'$3,000'), findsOneWidget);
  });

  testWidgets('the solo debug game visits ? and AUCTION, then plays on', (
    tester,
  ) async {
    final game = await openGame(
      tester,
      QuickPlayMode.onePlayer,
      die: 3,
      chance: const MoveToTile(22),
      rounds: null,
    );
    expect(find.text(r'$200,000'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    expect(game().canRoll, isFalse);

    await passTime(tester, const Duration(seconds: 2));
    expect(game().currentPlayer.position, 7);
    await tester.tap(find.text('Go'));
    await passTime(tester, const Duration(seconds: 2));
    await tester.tap(find.text('Buy'));
    await passTime(tester, const Duration(seconds: 2));
    expect(game().currentPlayer.position, 21);
    expect(find.byType(AuctionDialog), findsOneWidget);
    expect(find.byType(CityOfferDialog), findsNothing);
    await tester.tap(find.text('Cancel Auction'));
    await passTime(tester, const Duration(seconds: 2));
    expect(find.byType(AuctionDialog), findsNothing);
    expect(game().players.single.cash, 199650);
    expect(game().round, 2);

    // Three steps from AUCTION is London.
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 2500));
    await tester.tap(find.text('Buy'));
    await passTime(tester, const Duration(seconds: 2));
    expect(game().players.single.cash, 199230);
    expect(game().round, 3);
    expect(game().canRoll, isTrue);
  });

  testWidgets('ends after the last round and can be played again', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, rounds: 1);
    await rollSeven(tester);
    await rollSeven(tester);
    expect(find.text('Game Over'), findsOneWidget);
    expect(find.text("It's a draw!"), findsOneWidget);

    await tester.tap(find.text('Play Again'));
    await passTime(tester, const Duration(milliseconds: 500));
    expect(find.text('Game Over'), findsNothing);
    expect(game().round, 1);
    expect(game().players[0].position, 0);
    expect(game().canRoll, isTrue);
  });

  testWidgets('the result replaces an open leave question', (tester) async {
    await openGame(tester, QuickPlayMode.ai, rounds: 1);
    await tester.tap(find.text('Roll'));
    await tester.pump();
    await tester.tap(find.byTooltip('Leave game'));
    await passTime(tester, const Duration(seconds: 3));
    // The card opens on top of the question.
    await tester.tap(find.text('Collect'));
    await passTime(tester, const Duration(seconds: 7));
    expect(find.text('Leave game?'), findsNothing);
    expect(find.text('Game Over'), findsOneWidget);
  });

  group('endTurn', () {
    GameState state({
      int cash = 1000,
      int? rounds,
      int round = 1,
      int at = 1,
    }) => GameState(
      setup: GameSetup(
        mode: QuickPlayMode.twoPlayers,
        rounds: rounds,
        netWorthGoal: 3000,
      ),
      players: [
        const GamePlayer(name: 'A'),
        GamePlayer(name: 'B', cash: cash),
      ],
      round: round,
      currentIndex: at,
    );

    test('counts rounds without a limit when unlimited', () {
      final next = state(round: 500).endTurn();
      expect(next.round, 501);
      expect(next.phase, TurnPhase.ready);
    });

    test('lets everyone finish the last round', () {
      expect(state(rounds: 20, round: 20, at: 0).endTurn().currentIndex, 1);
      expect(state(rounds: 20, round: 20).endTurn().phase, TurnPhase.finished);
    });

    test('finishes when the goal is reached', () {
      final end = state(cash: 3000).endTurn();
      expect(end.phase, TurnPhase.finished);
      expect(end.leaders.single.name, 'B');
    });
  });

  testWidgets('roll tap is silent, then each pawn step taps', (tester) async {
    final sounds = <GameSound>[];
    GameSounds.debugOnPlay = sounds.add;
    addTearDown(() => GameSounds.debugOnPlay = null);

    await openGame(tester, QuickPlayMode.twoPlayers, die: 3);
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 500));

    expect(sounds, [GameSound.dice]);

    await passTime(tester, const Duration(seconds: 2));
    expect(sounds.where((sound) => sound == GameSound.tap), hasLength(3));
  });

  testWidgets('coins sound once whenever money moves', (tester) async {
    final sounds = <GameSound>[];
    GameSounds.debugOnPlay = sounds.add;
    addTearDown(() => GameSounds.debugOnPlay = null);
    int coins() => sounds.where((sound) => sound == GameSound.coin).length;

    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 3);
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 2500));
    expect(coins(), 0);

    await tester.tap(find.textContaining('Buy'));
    await passTime(tester, const Duration(seconds: 2));
    expect(game().ownerOf(3), 0);
    expect(coins(), 1);

    // Rent goes from one player to the other.
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 4));
    expect(game().players[1].cash, lessThan(GamePlayer.startingCash));
    expect(coins(), 2);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openGame(tester, QuickPlayMode.fourPlayers);
      expect(find.byType(PlayerPanel), findsNWidgets(4));
    });
  }
}
