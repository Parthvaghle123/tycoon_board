import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/core/widgets/game_card.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/home/presentation/pages/home_page.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';
import 'package:tycoon_board/features/quick_play/presentation/pages/quick_play_page.dart';
import 'package:tycoon_board/features/quick_play/presentation/widgets/game_setup_dialog.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.dark, home: const QuickPlayPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens from the home menu and goes back', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding_completed': true});
    await pumpApp(tester);
    for (final label in ['Continue as Guest', 'Quick Play']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.byType(QuickPlayPage), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickPlayPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('shows one mode per row, in order', (tester) async {
    await pumpPage(tester);
    final cards = find.byType(GameCard);
    // Tests run in debug mode, which adds the solo game.
    expect(cards, findsNWidgets(5));

    for (var i = 1; i < 5; i++) {
      final previous = tester.getRect(cards.at(i - 1));
      final card = tester.getRect(cards.at(i));
      expect(card.left, previous.left);
      expect(card.top, greaterThan(previous.bottom));
    }
  });

  Future<void> passTransition(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('every mode asks for the setup, then opens its game', (
    tester,
  ) async {
    await pumpPage(tester);
    for (final mode in QuickPlayMode.values) {
      await tester.ensureVisible(find.text(mode.title));
      await tester.pumpAndSettle();
      await tester.tap(find.text(mode.title));
      await tester.pumpAndSettle();
      expect(find.byType(GamePage), findsNothing);

      await tester.tap(find.text('Unlimited'));
      final hasGoal = mode != QuickPlayMode.onePlayer;
      if (hasGoal) {
        await tester.tap(find.text(r'$7,000'));
      } else {
        expect(find.text('Net Worth Goal'), findsNothing);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Game'));
      // The debug game soon opens a popup, so there is no settling here.
      await passTransition(tester);
      expect(
        tester.widget<GamePage>(find.byType(GamePage)).setup,
        GameSetup(
          mode: mode,
          rounds: null,
          netWorthGoal: hasGoal ? 7000 : null,
        ),
      );

      await tester.tap(find.byTooltip('Leave game'));
      await passTransition(tester);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.byType(GamePage), findsNothing);
    }
  });

  testWidgets('the setup offers every option and can be closed', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text('Play with AI'));
    await tester.pumpAndSettle();
    for (final option in ['20', '30', 'Unlimited', r'$3,000', r'$5,000']) {
      expect(find.text(option), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(GameSetupDialog), findsNothing);
    expect(find.byType(GamePage), findsNothing);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpPage(tester);
      await tester.tap(find.text('Play with AI'));
      await tester.pumpAndSettle();
      expect(find.byType(GameSetupDialog), findsOneWidget);
    });
  }
}
