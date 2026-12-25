import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/board_tile.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/game/presentation/widgets/board_tile_view.dart';
import 'package:tycoon_board/features/game/presentation/widgets/player_panel.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// Opens a game in which the die always shows [die].
Future<GameState Function()> openGame(
  WidgetTester tester,
  QuickPlayMode mode, {
  int die = 3,
  int? rounds = 20,
}) async {
  final setup = (mode: mode, rounds: rounds, netWorthGoal: 3000);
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

    expect(game().players[0].tile.name, 'Bangkok');
    expect(game().players[1].position, 0);
    expect(game().currentIndex, 1);
    expect(find.text("Player 2's turn"), findsOneWidget);
  });

  testWidgets('the robot takes its turn by itself', (tester) async {
    final game = await openGame(tester, QuickPlayMode.ai);
    await tester.tap(find.text('Roll'));
    await passTime(tester, const Duration(seconds: 10));

    expect(game().players[0].position, 3);
    expect(game().players[1].position, 3);
    expect(game().canRoll, isTrue);
    expect(find.text('Your turn'), findsOneWidget);
  });

  testWidgets('pawns continue past the end of the board', (tester) async {
    final game = await openGame(tester, QuickPlayMode.twoPlayers, die: 6);
    for (var turn = 0; turn < 9; turn++) {
      await tester.tap(find.text('Roll'));
      await passTime(tester, const Duration(seconds: 6));
    }
    expect(game().players[0].position, 30 % 28);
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

  testWidgets('everyone starts with \$1,000 and the setup is shown', (
    tester,
  ) async {
    await openGame(tester, QuickPlayMode.fourPlayers);
    expect(find.text(r'$1,000'), findsNWidgets(4));
    expect(find.text('1 / 20'), findsOneWidget);
    expect(find.text(r'$3,000'), findsOneWidget);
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
