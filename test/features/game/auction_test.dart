import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/game/presentation/widgets/auction_dialog.dart';
import 'package:tycoon_board/features/game/presentation/widgets/auction_items.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// Starts with the given [players].
class _PreparedGame extends GameController {
  _PreparedGame(super.setup, this.players);

  final List<GamePlayer> players;

  @override
  GameState build() => super.build().copyWith(players: players);
}

Future<void> passTime(WidgetTester tester, int milliseconds) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Rolls a one for the first player.
Future<GameState Function()> openAuction(
  WidgetTester tester,
  List<GamePlayer> players, {
  QuickPlayMode mode = QuickPlayMode.threePlayers,
}) async {
  final GameSetup setup = (mode: mode, rounds: 20, netWorthGoal: 7000);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dieProvider.overrideWithValue(() => 1),
        gameControllerProvider.overrideWith2(
          (setup) => _PreparedGame(setup, players),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: GamePage(setup: setup),
      ),
    ),
  );
  await tester.pump();
  await tester.ensureVisible(find.text('Roll'));
  await tester.tap(find.text('Roll'));
  await passTime(tester, 2000);
  final container = ProviderScope.containerOf(
    tester.element(find.byType(GamePage)),
  );
  return () => container.read(gameControllerProvider(setup));
}

Finder inAuction(String text) =>
    find.descendant(of: find.byType(AuctionDialog), matching: find.text(text));

const people = [
  GamePlayer(name: 'Player 1', position: 20, cities: {1: 0, 22: 1}),
  GamePlayer(name: 'Player 2', cities: {2: 0}),
  GamePlayer(name: 'Player 3', cities: {27: 0}),
];

void main() {
  Future<void> tap(WidgetTester tester, String text, [int wait = 300]) async {
    await tester.ensureVisible(inAuction(text));
    await tester.pump();
    await tester.tap(inAuction(text));
    await passTime(tester, wait);
  }

  /// Adds a box through the "Add Item" list of a player.
  Future<void> add(WidgetTester tester, int player, String box) async {
    final slot = find.byKey(ValueKey('add-item-$player'));
    await tester.ensureVisible(slot);
    await tester.pump();
    await tester.tap(slot);
    await passTime(tester, 300);
    Finder inList(String text) => find.descendant(
      of: find.byType(AddItemDialog),
      matching: find.text(text),
    );
    await tester.ensureVisible(inList(box));
    await tester.pump();
    await tester.tap(inList(box));
    await passTime(tester, 300);
    expect(find.byType(AddItemDialog), findsNothing);
    expect(inAuction(box), findsOneWidget);
    // One box each, so there is no place for a second one.
    expect(slot, findsNothing);
  }

  test('a second box takes the place of the first', () {
    final game = GameState(
      setup: (mode: QuickPlayMode.threePlayers, rounds: 20, netWorthGoal: 7000),
      players: people,
      auction: const Auction(),
    ).toggleOffer(1).toggleOffer(2).toggleOffer(22);
    expect(game.auction!.offered, {2, 22});
  });

  testWidgets('the list has the boxes of one player only', (tester) async {
    await openAuction(tester, people);
    expect(inAuction('Add Item'), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('add-item-0')));
    await passTime(tester, 300);
    final items = find.descendant(
      of: find.byType(AddItemDialog),
      matching: find.byType(AuctionItem),
    );
    expect(items, findsNWidgets(2));
    // Paris, bought for $350 and upgraded for $295.
    expect(find.text(r'$645'), findsOneWidget);
  });

  testWidgets('the list says so when there is nothing to add', (tester) async {
    await openAuction(tester, const [
      GamePlayer(name: 'Player 1', position: 20),
      GamePlayer(name: 'Player 2'),
    ], mode: QuickPlayMode.twoPlayers);
    await tester.tap(find.byKey(const ValueKey('add-item-1')));
    await passTime(tester, 300);
    expect(find.textContaining('Nothing to add yet'), findsOneWidget);
  });

  testWidgets('an open list closes with the auction', (tester) async {
    final game = await openAuction(tester, people);
    await tester.tap(find.byKey(const ValueKey('add-item-0')));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await passTime(tester, 2000);
    expect(find.byType(AddItemDialog), findsNothing);
    expect(find.byType(AuctionDialog), findsNothing);
    expect(game().currentIndex, 1);
  });

  testWidgets('shows all players and swaps their boxes', (tester) async {
    final game = await openAuction(tester, people);
    for (final name in ['Player 1', 'Player 2', 'Player 3']) {
      expect(inAuction(name), findsOneWidget);
    }
    expect(inAuction('Accept'), findsNothing);

    await add(tester, 0, 'Paris');
    await add(tester, 2, 'New York');
    await tap(tester, 'Accept');
    expect(inAuction('Trade'), findsOneWidget);

    // A tap on the added box takes it back. The offer has then changed, so it
    // has to be accepted again.
    await tap(tester, 'Paris');
    expect(inAuction('Paris'), findsNothing);
    expect(inAuction('Trade'), findsNothing);
    await add(tester, 0, 'Paris');
    expect(inAuction('Trade'), findsNothing);
    await tap(tester, 'Accept');
    await tap(tester, 'Trade', 500);

    expect(find.byType(AuctionDialog), findsNothing);
    expect(find.text('Traded with Player 3'), findsOneWidget);
    expect(game().players[0].cities, {1: 0, 27: 0});
    expect(game().players[1].cities, {2: 0});
    // Paris keeps its upgrade.
    expect(game().players[2].cities, {22: 1});
    await passTime(tester, 1500);
    expect(game().currentIndex, 1);
    expect(game().canRoll, isTrue);
  });

  testWidgets('another player only cancels for themselves', (tester) async {
    final game = await openAuction(tester, people);
    expect(inAuction('Cancel'), findsNWidgets(2));
    await tester.tap(inAuction('Cancel').first);
    await passTime(tester, 300);
    expect(inAuction('Cancelled'), findsOneWidget);
    expect(game().phase, TurnPhase.auction);

    // Nobody is left to trade with.
    await tap(tester, 'Cancel', 500);
    expect(find.byType(AuctionDialog), findsNothing);
    await passTime(tester, 1500);
    expect(game().currentIndex, 1);
  });

  testWidgets('the player on AUCTION cancels for everyone', (tester) async {
    final game = await openAuction(tester, people);
    await add(tester, 0, 'Paris');
    await tap(tester, 'Cancel Auction', 500);
    expect(find.byType(AuctionDialog), findsNothing);
    expect(find.text('Auction cancelled'), findsOneWidget);
    expect(game().players[0].cities, people[0].cities);
    await passTime(tester, 1500);
    expect(game().currentIndex, 1);
  });

  testWidgets('closes when the time runs out', (tester) async {
    final game = await openAuction(tester, people);
    expect(game().secondsLeft, greaterThan(57));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await passTime(tester, 2000);
    expect(find.byType(AuctionDialog), findsNothing);
    expect(game().currentIndex, 1);
    expect(game().canRoll, isTrue);
  });

  testWidgets('the robot agrees unless it loses value', (tester) async {
    final game = await openAuction(tester, const [
      GamePlayer(name: 'You', position: 20, cities: {1: 0, 22: 0}),
      GamePlayer(name: 'Robot', isAi: true, cities: {5: 0}),
    ], mode: QuickPlayMode.ai);
    await add(tester, 1, 'Cairo');
    await add(tester, 0, 'Rio');
    expect(
      inAuction(r'The robot wants a box worth $150 or more'),
      findsOneWidget,
    );
    expect(inAuction('Trade'), findsNothing);
    await tap(tester, 'Rio');
    await add(tester, 0, 'Paris');
    await tap(tester, 'Trade');
    expect(game().players[0].cities, {1: 0, 5: 0});
    expect(game().players[1].cities, {22: 0});
    // Abandons the robot's turn.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("the person can trade or cancel in the robot's auction", (
    tester,
  ) async {
    final game = await openAuction(tester, const [
      GamePlayer(name: 'You', cities: {22: 0}),
      GamePlayer(name: 'Robot', isAi: true, position: 20, cities: {5: 0}),
    ], mode: QuickPlayMode.ai);
    // You land on Rio; the robot goes next.
    await tester.tap(find.text('Pass'));
    await passTime(tester, 4500);
    expect(find.byType(AuctionDialog), findsOneWidget);
    expect(inAuction('Cancel Auction'), findsNothing);
    await tap(tester, 'Cancel', 2000);
    expect(find.byType(AuctionDialog), findsNothing);
    expect(game().currentIndex, 0);
    expect(game().canRoll, isTrue);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openAuction(tester, const [
      GamePlayer(name: 'Player 1', position: 20, cities: {18: 0, 23: 3}),
      GamePlayer(name: 'Player 2', cities: {27: 3}),
      GamePlayer(name: 'Player 3'),
      GamePlayer(name: 'Player 4', cities: {1: 0, 2: 0, 3: 0, 5: 0}),
    ], mode: QuickPlayMode.fourPlayers);
    await add(tester, 0, 'Electricity');
    await add(tester, 1, 'New York');
    await tap(tester, 'Accept');
    expect(inAuction('Trade'), findsOneWidget);
  });
}
