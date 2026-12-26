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
  final GameSetup setup = GameSetup(mode: mode, rounds: 20, netWorthGoal: 7000);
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
  Finder slot(int player) => find.byKey(ValueKey('add-item-$player'));
  Finder inList(String text) => find.descendant(
    of: find.byType(AddItemDialog),
    matching: find.text(text),
  );
  Future<void> tapOn(
    WidgetTester tester,
    Finder finder, [
    int wait = 300,
  ]) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await passTime(tester, wait);
  }

  /// Adds a box of [player] through their list.
  Future<void> add(WidgetTester tester, int player, String box) async {
    await tapOn(tester, slot(player));
    await tapOn(tester, inList(box));
    await tapOn(tester, inList('Add'));
    expect(find.byType(AddItemDialog), findsNothing);
    expect(inAuction(box), findsOneWidget);
  }

  testWidgets('players add their boxes in turn, then the host trades', (
    tester,
  ) async {
    final game = await openAuction(tester, people);
    for (final name in ['Player 1', 'Player 2', 'Player 3']) {
      expect(inAuction(name), findsOneWidget);
    }
    await add(tester, 0, 'Paris');
    expect(inAuction('Player 2: Offer your box'), findsOneWidget);
    expect(inAuction('Trade'), findsNothing);
    await add(tester, 1, 'Delhi');
    await add(tester, 2, 'New York');

    expect(inAuction('Player 1: Choose a trade'), findsOneWidget);
    expect(inAuction('Trade'), findsNWidgets(2));
    await tapOn(tester, inAuction('Trade').last, 500);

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

  testWidgets('nobody can add a box for another player', (tester) async {
    final game = await openAuction(tester, people);
    // Only player 1 can act now.
    expect(inAuction('Add Item'), findsOneWidget);
    for (final other in [1, 2]) {
      await tapOn(tester, slot(other));
      expect(find.byType(AddItemDialog), findsNothing);
    }
    // Their list has only their own boxes.
    await tapOn(tester, slot(0));
    expect(
      find.descendant(
        of: find.byType(AddItemDialog),
        matching: find.byType(BoxDeed),
      ),
      findsNWidgets(2),
    );
    // Paris, bought for $350 and upgraded for $295.
    expect(inList(r'$645'), findsOneWidget);
    expect(inList('Delhi'), findsNothing);

    // The rules refuse it as well.
    final state = game();
    expect(state.offerItem(2).auction!.offers, isEmpty);
    expect(state.offerItem(1).auction!.offers, {0: 1});
    expect(state.offerItem(1).offerItem(22).auction!.offers, {0: 1});
  });

  testWidgets('nothing is added before a box is chosen', (tester) async {
    final game = await openAuction(tester, people);
    await tapOn(tester, slot(0));
    await tapOn(tester, inList('Add'));
    expect(find.byType(AddItemDialog), findsOneWidget);
    await tapOn(tester, inList('Close'));
    expect(find.byType(AddItemDialog), findsNothing);
    expect(game().auction!.offers, isEmpty);
    expect(game().auction!.activeIndex, 0);
  });

  testWidgets('the auction is hidden while a list is open', (tester) async {
    await openAuction(tester, people);
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: inAuction('Auction').first,
                matching: find.descendant(
                  of: find.byType(AuctionDialog),
                  matching: find.byType(FadeTransition),
                ),
              )
              .last,
        )
        .opacity
        .value;

    expect(opacity(), 1);
    await tapOn(tester, slot(0));
    expect(opacity(), 0);
    await tapOn(tester, inList('Close'));
    expect(opacity(), 1);

    // A tap beside the list closes it too.
    await tapOn(tester, slot(0));
    expect(opacity(), 0);
    await tester.tapAt(const Offset(5, 5));
    await passTime(tester, 300);
    expect(find.byType(AddItemDialog), findsNothing);
    expect(opacity(), 1);

    await add(tester, 0, 'Paris');
    expect(opacity(), 1);
  });

  testWidgets('another player only cancels for themselves', (tester) async {
    final game = await openAuction(tester, people);
    await add(tester, 0, 'Rio');
    await tapOn(tester, inAuction('Cancel'));
    expect(inAuction('Cancelled'), findsOneWidget);
    expect(game().phase, TurnPhase.auction);
    expect(game().auction!.activeIndex, 2);

    // Nobody is left to trade with.
    await tapOn(tester, inAuction('Cancel'), 500);
    expect(find.byType(AuctionDialog), findsNothing);
    await passTime(tester, 1500);
    expect(game().currentIndex, 1);
  });

  testWidgets('the player on AUCTION cancels for everyone', (tester) async {
    final game = await openAuction(tester, people);
    await tapOn(tester, inAuction('Cancel Auction'), 500);
    expect(find.byType(AuctionDialog), findsNothing);
    expect(find.text('Auction cancelled'), findsOneWidget);
    expect(game().players[0].cities, people[0].cities);
    await passTime(tester, 1500);
    expect(game().currentIndex, 1);
  });

  testWidgets('players without boxes are passed over', (tester) async {
    final game = await openAuction(tester, const [
      GamePlayer(name: 'Player 1', position: 20),
      GamePlayer(name: 'Player 2'),
    ], mode: QuickPlayMode.twoPlayers);
    expect(inAuction('No boxes'), findsOneWidget);
    await tapOn(tester, slot(0));
    expect(find.textContaining('Nothing to add yet'), findsOneWidget);
    await tapOn(tester, inList('Close'));
    await tapOn(tester, inAuction('Cancel Auction'), 2000);
    expect(game().currentIndex, 1);
  });

  group('when the time runs out', () {
    Future<void> passMinute(WidgetTester tester) async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await passTime(tester, 500);
    }

    testWidgets('the host ends the auction', (tester) async {
      final game = await openAuction(tester, people);
      await tapOn(tester, slot(0));
      await passMinute(tester);
      await passTime(tester, 1500);
      expect(find.byType(AddItemDialog), findsNothing);
      expect(find.byType(AuctionDialog), findsNothing);
      expect(game().currentIndex, 1);
      expect(game().canRoll, isTrue);
    });

    testWidgets('another player is out, and the next one is up', (
      tester,
    ) async {
      final game = await openAuction(tester, people);
      await add(tester, 0, 'Rio');
      await tapOn(tester, slot(1));
      expect(find.byType(AddItemDialog), findsOneWidget);
      await passMinute(tester);
      // Their list does not stay open for the next player.
      expect(find.byType(AddItemDialog), findsNothing);
      expect(find.byType(AuctionDialog), findsOneWidget);
      expect(inAuction('Add Item').hitTestable(), findsOneWidget);
      expect(game().auction!.activeIndex, 2);
      expect(game().secondsLeft, greaterThan(55));
    });
  });

  group('the robot', () {
    testWidgets('chooses its own box, worth no more than yours', (
      tester,
    ) async {
      final game = await openAuction(tester, const [
        GamePlayer(name: 'You', position: 20, cities: {22: 0}),
        GamePlayer(name: 'Robot', isAi: true, cities: {1: 0, 5: 0, 27: 0}),
      ], mode: QuickPlayMode.ai);
      await add(tester, 0, 'Paris');
      expect(inAuction('Add Item'), findsNothing);
      await passTime(tester, 1500);
      expect(inAuction('Cairo'), findsOneWidget);
      await tapOn(tester, inAuction('Trade'));
      expect(game().players[0].cities, {5: 0});
      expect(game().players[1].cities, {1: 0, 27: 0, 22: 0});
      // Abandons the robot's turn.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('cancels when all its boxes are worth more', (tester) async {
      await openAuction(tester, const [
        GamePlayer(name: 'You', position: 20, cities: {1: 0}),
        GamePlayer(name: 'Robot', isAi: true, cities: {27: 0}),
      ], mode: QuickPlayMode.ai);
      await add(tester, 0, 'Rio');
      await passTime(tester, 1500);
      expect(inAuction('Cancelled'), findsOneWidget);
      expect(inAuction('No trade this time'), findsOneWidget);
      await tapOn(tester, inAuction('Cancel Auction'), 500);
      expect(find.byType(AuctionDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (box, city, isTraded) in [
      ('Paris', 22, true),
      ('Rio', 1, false),
    ]) {
      testWidgets('as the host it ${isTraded ? 'takes' : 'refuses'} $box', (
        tester,
      ) async {
        final game = await openAuction(tester, const [
          GamePlayer(name: 'You', cities: {1: 0, 22: 0}),
          GamePlayer(name: 'Robot', isAi: true, position: 20, cities: {5: 0}),
        ], mode: QuickPlayMode.ai);
        // You land on your own Rio; the robot goes next.
        await passTime(tester, 5000);
        expect(inAuction('Cairo'), findsOneWidget);
        await add(tester, 0, box);
        await passTime(tester, 1700);
        expect(find.byType(AuctionDialog), findsNothing);
        expect(game().ownerOf(city), isTraded ? 1 : 0);
        expect(game().ownerOf(5), isTraded ? 0 : 1);
        await passTime(tester, 1500);
        expect(game().canRoll, isTrue);
      });
    }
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
    await add(tester, 3, 'Bangkok');
    expect(inAuction('Trade'), findsNWidgets(2));
  });
}
