import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/features/home/presentation/widgets/game_mode_card.dart';

import '../../helpers/pump_app.dart';

Future<void> openHome(WidgetTester tester, {bool asGuest = false}) async {
  await pumpApp(tester);
  final button = find.text(
    asGuest ? 'Continue as Guest' : 'Continue with Google',
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding_completed': true});
  });

  testWidgets('shows the signed-in player', (tester) async {
    await openHome(tester);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Pro Member'), findsOneWidget);
  });

  testWidgets('guests are not shown as pro members', (tester) async {
    await openHome(tester, asGuest: true);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Pro Member'), findsNothing);
  });

  testWidgets('menu cards are laid out two per row', (tester) async {
    await openHome(tester);
    Offset at(String title) => tester.getTopLeft(
      find.ancestor(of: find.text(title), matching: find.byType(GameModeCard)),
    );
    expect(at('Quick Play').dy, at('Multiplayer').dy);
    expect(at('Profile').dy, at('Settings').dy);
    expect(at('Profile').dy, greaterThan(at('Quick Play').dy));
    expect(at('Profile').dx, at('Quick Play').dx);
  });

  testWidgets('unbuilt features say so', (tester) async {
    await openHome(tester);
    await tester.ensureVisible(find.text('Multiplayer'));
    await tester.tap(find.text('Multiplayer'));
    await tester.pumpAndSettle();
    expect(find.text('Multiplayer is coming soon.'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openHome(tester);
      expect(find.text('Asha'), findsOneWidget);
    });
  }
}
