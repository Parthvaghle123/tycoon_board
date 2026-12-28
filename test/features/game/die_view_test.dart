import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/audio/game_sounds.dart';
import 'package:tycoon_board/features/game/presentation/widgets/die_view.dart';

Future<void> pumpDie(
  WidgetTester tester,
  int value, {
  bool isRolling = false,
}) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: DieView(value: value, isRolling: isRolling, size: 80),
    ),
  ),
);

void main() {
  testWidgets('tumbles while rolling, then lies still', (tester) async {
    await pumpDie(tester, 2);
    expect(find.bySemanticsLabel('Die showing 2'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    await pumpDie(tester, 5, isRolling: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel('Die rolling'), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pump(DieView.rollDuration);
    await pumpDie(tester, 5);
    expect(find.bySemanticsLabel('Die showing 5'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('sounds once for every throw', (tester) async {
    final sounds = <GameSound>[];
    GameSounds.debugOnPlay = sounds.add;
    addTearDown(() => GameSounds.debugOnPlay = null);

    await pumpDie(tester, 2);
    expect(sounds, isEmpty);
    await pumpDie(tester, 5, isRolling: true);
    await tester.pumpAndSettle();
    await pumpDie(tester, 5);
    expect(sounds, [GameSound.dice]);
    await pumpDie(tester, 5, isRolling: true);
    await tester.pumpAndSettle();
    expect(sounds, [GameSound.dice, GameSound.dice]);
  });
}
