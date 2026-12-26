import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/app/app.dart';
import 'package:tycoon_board/core/constants/app_assets.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/auth/domain/app_user.dart';
import 'package:tycoon_board/features/auth/presentation/pages/login_page.dart';
import 'package:tycoon_board/features/auth/presentation/providers/auth_providers.dart';
import 'package:tycoon_board/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:tycoon_board/features/splash/presentation/pages/splash_page.dart';

import '../../helpers/pump_app.dart';

class _SlowAuthRepository extends FakeAuthRepository {
  final user = StreamController<AppUser?>();

  @override
  Stream<AppUser?> authStateChanges() => user.stream;
}

class _Onboarded extends OnboardingCompletedNotifier {
  @override
  bool build() => true;
}

void main() {
  testWidgets('stays until the bar is full and the login is known', (
    tester,
  ) async {
    final auth = _SlowAuthRepository();
    addTearDown(auth.user.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          onboardingCompletedProvider.overrideWith(_Onboarded.new),
        ],
        child: const TycoonBoardApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SplashPage), findsOneWidget);

    // The bar is full, but the login is still loading.
    await tester.pumpAndSettle();
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);

    auth.user.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('shows at once and reads nothing before the start is done', (
    tester,
  ) async {
    final startUp = Completer<void>();
    var isRead = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWith((_) {
            isRead = true;
            return FakeAuthRepository();
          }),
          onboardingCompletedProvider.overrideWith(() {
            isRead = true;
            return _Onboarded();
          }),
        ],
        child: TycoonBoardApp(startUp: startUp.future),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SplashPage), findsOneWidget);
    expect(isRead, isFalse);

    startUp.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('precache has the board ready', (tester) async {
    imageCache.clear();
    await tester.runAsync(SplashPage.precache);
    final key = await const AssetImage(AppAssets.onboardingBoard)
        .obtainKey(ImageConfiguration.empty);
    expect(imageCache.statusForKey(key).keepAlive, isTrue);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var isFinished = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: SplashPage(onFinished: () => isFinished = true),
        ),
      );
      await tester.pumpAndSettle();
      expect(isFinished, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
