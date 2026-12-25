import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/board_tile.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/game/presentation/widgets/board_tile_view.dart';
import 'package:tycoon_board/features/game/presentation/widgets/city_dialogs.dart';
import 'package:tycoon_board/features/game/presentation/widgets/jail_dialog.dart';
import 'package:tycoon_board/features/game/presentation/widgets/player_panel.dart';
import 'package:tycoon_board/features/game/presentation/widgets/start_bonus_badge.dart';
import 'package:tycoon_board/features/game/presentation/widgets/turn_clock.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// Opens a game in which the die always shows [die]. A die has no 7, but it
/// leads to the "?" corner, the nearest tile without an offer.
Future<GameState Function()> openGame(
  WidgetTester tester,
  QuickPlayMode mode, {
  int die = 7,
  int? rounds = 20,
}) async {
  final setup = (
    mode: mode,
    rounds: rounds,
    netWorthGoal: mode == QuickPlayMode.onePlayer ? null : 3000,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [dieProvider.overrideWithValue(() => die)],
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

/// Lets game time pass in small steps, so each timer can start the next one.
Future<void> passTime(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

void main() {
  test('the board has 28 tiles with a corner on every seventh', () {
    expect(boardTiles, hasLength(28));
    for (final (index, tile) in boardTiles.indexed) {
      expect(tile.type.isCorner, index % 7 == 0, reason: tile.name);
    }
  });

  testWidgets('tiles are placed clockwise from the bottom left', (
    tester,
  ) async {
    await openGame(tester, QuickPlayMode.twoPlayers);
    Offset at(int index) =>
        tester.getCenter(find.byType(BoardTileView).at(index));

    expect(at(0).dx, at(7).dx);
    expect(at(0).dy, greaterThan(at(7).dy));
    expect(at(7).dy, at(14).dy);
    expect(at(14).dx, greaterThan(at(7).dx));
    expect(at(14).dx, at(21).dx);
    expect(at(21).dy, at(0).dy);
  });

  testWidgets('rolling moves the pawn and passes the turn', (tester) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers);
    expect(find.byType(PlayerPanel), findsNWidgets(2));

    await tester.tap(find.text('Roll'));
    await tester.pump();
    expect(game().phase, TurnPhase.rolling);

    // A second tap during the turn must not roll again.
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 5));

    expect(game().players[0].tile.name, 'Chance');
    expect(game().players[1].position, 0);
    expect(game().currentIndex, 1);
    expect(find.text("Player 2's turn"), findsOneWidget);
  });

  testWidgets('the robot takes its turn by itself', (tester) async {
    final game = await openGame(tester, QuickPlayMode.ai);
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 10));

    expect(game().players[0].position, 7);
    expect(game().players[1].position, 7);
    expect(game().canRoll, isTrue);
    expect(find.text('Your turn'), findsOneWidget);
  });

  testWidgets('pawns continue past the end of the board', (tester) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 6);
    for (var turn = 0; turn < 9; turn++) {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 4));
      if (find.text('Pass').evaluate().isNotEmpty) {
        await tester.tap(find.text('Pass'));
      }
      await passTime(tester, const Duration(seconds: 2));
    }
    expect(game().players[0].position, 30 % 28);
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

  group('jail', () {
    /// Rolls until player 1 is on JAIL; player 2 is one roll behind.
    Future<GameState Function()> openAtJail(WidgetTester tester) async {
      final game = await openGame(tester, QuickPlayMode.twoPlayers);
      for (var turn = 0; turn < 3; turn++) {
        await tester.tap(find.text('Roll'));
        await passTime(tester, Duration(seconds: turn < 2 ? 5 : 3));
      }
      expect(find.byType(JailDialog), findsOneWidget);
      return game;
    }

    testWidgets('paying keeps the player free', (tester) async {
      final game = await openAtJail(tester);
      await tester.tap(find.text('Buy'));
      await passTime(tester, const Duration(seconds: 2));
      expect(game().players[0].cash, 850);
      expect(game().players[0].isJailed, isFalse);
      expect(game().currentIndex, 1);
    });

    testWidgets('passing costs three turns', (tester) async {
      final game = await openAtJail(tester);
      await tester.tap(find.text('Pass'));
      await passTime(tester, const Duration(seconds: 2));
      expect(game().players[0].cash, 1000);

      // Player 2 has three turns in a row, on 14, 21 and 28 (START).
      for (var missed = 0; missed < 3; missed++) {
        expect(game().players[0].jailTurns, 3 - missed);
        expect(game().currentIndex, 1);
        await tester.tap(find.text('Roll'));
        await passTime(tester, const Duration(seconds: 3));
        if (missed == 0) await tester.tap(find.text('Buy'));
        await passTime(tester, const Duration(seconds: 5));
      }
      expect(game().players[0].isJailed, isFalse);

      // Player 1 is still on JAIL, and may roll after player 2's next turn.
      expect(game().currentIndex, 1);
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 5));
      expect(game().currentIndex, 0);
      expect(game().canRoll, isTrue);
      expect(game().players[0].position, 14);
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

  testWidgets('the solo debug game starts rich and has no goal', (
    tester,
  ) async {
    final game = await openGame(
      tester,
      QuickPlayMode.onePlayer,
      die: 3,
      rounds: null,
    );
    expect(find.text(r'$200,000'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);

    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(milliseconds: 2500));
    await tester.tap(find.text('Buy'));
    await passTime(tester, const Duration(seconds: 2));
    expect(game().players.single.cash, 199870);
    expect(game().round, 2);
    expect(game().canRoll, isTrue);
  });

  testWidgets('ends after the last round and can be played again', (
    tester,
  ) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, rounds: 1);
    for (var turn = 0; turn < 2; turn++) {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 5));
    }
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
    await passTime(tester, const Duration(seconds: 10));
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
      setup: (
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
