import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/core/widgets/game_card.dart';
import 'package:tycoon_board/features/home/presentation/pages/home_page.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';
import 'package:tycoon_board/features/quick_play/presentation/pages/quick_play_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const QuickPlayPage()),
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
    expect(cards, findsNWidgets(4));

    for (var i = 1; i < 4; i++) {
      final previous = tester.getRect(cards.at(i - 1));
      final card = tester.getRect(cards.at(i));
      expect(card.left, previous.left);
      expect(card.top, greaterThan(previous.bottom));
    }
  });

  testWidgets('every mode responds to a tap', (tester) async {
    await pumpPage(tester);
    for (final mode in QuickPlayMode.values) {
      await tester.ensureVisible(find.text(mode.title));
      await tester.pumpAndSettle();
      await tester.tap(find.text(mode.title));
      await tester.pumpAndSettle();
      expect(find.text('${mode.title} is coming soon.'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(GameCard).first))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }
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
      expect(find.byType(QuickPlayPage), findsOneWidget);
    });
  }
}
