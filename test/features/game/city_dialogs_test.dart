import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/widgets/city_dialogs.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// Shows the offer for the city that [player] is on.
Future<void> pumpOffer(WidgetTester tester, GamePlayer player) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: CityOfferDialog(
        game: GameState(
          setup: (
            mode: QuickPlayMode.twoPlayers,
            rounds: 20,
            netWorthGoal: 3000,
          ),
          players: [
            player,
            const GamePlayer(name: 'Player 2'),
          ],
          phase: TurnPhase.deciding,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a free city shows the cash left and the rent to earn', (
    tester,
  ) async {
    await pumpOffer(
      tester,
      const GamePlayer(name: 'Player 1', position: 3, cities: {5: 0}),
    );
    expect(find.text('Buy'), findsOneWidget);
    expect(find.text(r'$870'), findsOneWidget);
    // In the rent list, and as the rent that two blue cities will bring.
    expect(find.text(r'$30'), findsNWidgets(2));
  });

  testWidgets('the rent list names the cities, owned ones first', (
    tester,
  ) async {
    await pumpOffer(
      tester,
      const GamePlayer(name: 'Player 1', position: 3, cities: {6: 0}),
    );
    // Madrid is owned, so it is in the rows for two and three cities.
    expect(find.text('Madrid'), findsNWidgets(2));
    expect(find.text('Cairo'), findsOneWidget);
    // Bangkok is in all three rows and in the title.
    expect(find.text('Bangkok'), findsNWidgets(4));
  });

  testWidgets('an owned city shows the next upgrade', (tester) async {
    await pumpOffer(
      tester,
      const GamePlayer(name: 'Player 1', position: 2, cities: {1: 0, 2: 1}),
    );
    expect(find.text('Upgrade'), findsOneWidget);
    expect(find.text(r'$875'), findsOneWidget);
    // The cost, the rent it brings, and the rent list.
    expect(find.text(r'$125'), findsNWidgets(3));
  });

  testWidgets('says so when there is not enough cash', (tester) async {
    await pumpOffer(
      tester,
      const GamePlayer(name: 'Player 1', position: 27, cash: 100),
    );
    expect(find.text('Not enough cash'), findsOneWidget);
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(find.byType(CityOfferDialog), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpOffer(
      tester,
      const GamePlayer(name: 'Player 1', position: 23, cash: 12000),
    );
    await tester.ensureVisible(find.text('Buy'));
  });
}
