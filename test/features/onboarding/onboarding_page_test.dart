import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/features/auth/presentation/pages/login_page.dart';
import 'package:tycoon_board/features/onboarding/presentation/pages/onboarding_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('walks through all pages and is not shown again', (tester) async {
    await pumpApp(tester);
    expect(find.text('Tycoon Board'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Play Together\nIn Multiplayer'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Play with AI'), findsOneWidget);
    expect(find.text('Next'), findsNothing);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);

    await pumpApp(tester);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpApp(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Get Started'), findsOneWidget);
    });
  }
}
