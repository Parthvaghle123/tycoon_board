import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/core/widgets/face_emoji.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/widgets/game_dialogs.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

Future<void> pumpResult(WidgetTester tester, List<GamePlayer> players) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: GameOverDialog(
        game: GameState(
          setup: GameSetup(
            mode: QuickPlayMode.ai,
            rounds: 20,
            netWorthGoal: 3000,
          ),
          players: players,
          phase: TurnPhase.finished,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<FaceMood> moods(WidgetTester tester) => [
  for (final face in tester.widgetList<FaceEmoji>(find.byType(FaceEmoji)))
    face.mood,
];

void main() {
  testWidgets('a win shows the trophy', (tester) async {
    await pumpResult(tester, const [
      GamePlayer(name: 'You', cash: 3200),
      GamePlayer(name: 'Robot', isAi: true, cash: 700),
    ]);
    expect(find.text('You win!'), findsOneWidget);
    expect(find.bySemanticsLabel('Trophy'), findsOneWidget);
    // Only the loser's row has a face.
    expect(moods(tester), [FaceMood.sad]);
  });

  testWidgets('losing to the robot shows the sad face', (tester) async {
    await pumpResult(tester, const [
      GamePlayer(name: 'You', cash: 700),
      GamePlayer(name: 'Robot', isAi: true, cash: 3200),
    ]);
    expect(find.text('You lose!'), findsOneWidget);
    expect(find.bySemanticsLabel('Trophy'), findsNothing);
    expect(moods(tester), [FaceMood.sad, FaceMood.sad]);
  });

  testWidgets('a bankrupt player loses, however much they own', (tester) async {
    await pumpResult(tester, const [
      // Worth $1,290 with London, Tokyo and New York.
      GamePlayer(name: 'You', cash: -500, cities: {24: 1, 26: 1, 27: 0}),
      GamePlayer(name: 'Robot', isAi: true, cash: 700),
    ]);
    expect(find.text('You lose!'), findsOneWidget);
    expect(find.text(r'Your cash fell to -$500'), findsOneWidget);
    expect(find.text('Lost'), findsOneWidget);
  });

  testWidgets('a winner among people gets the trophy', (tester) async {
    await pumpResult(tester, const [
      GamePlayer(name: 'Player 1', cash: 700),
      GamePlayer(name: 'Player 2', cash: 3200),
    ]);
    expect(find.text('Player 2 wins!'), findsOneWidget);
    expect(find.bySemanticsLabel('Trophy'), findsOneWidget);
  });

  testWidgets('a draw has no trophy and no losers', (tester) async {
    await pumpResult(tester, const [
      GamePlayer(name: 'Player 1'),
      GamePlayer(name: 'Player 2'),
    ]);
    expect(find.text("It's a draw!"), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(moods(tester), [FaceMood.neutral]);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpResult(tester, const [
      GamePlayer(name: 'Player 1', cash: 13200),
      GamePlayer(name: 'Player 2'),
      GamePlayer(name: 'Player 3'),
      GamePlayer(name: 'Player 4'),
    ]);
    await tester.ensureVisible(find.text('Exit'));
  });
}
