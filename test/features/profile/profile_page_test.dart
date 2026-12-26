import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/auth/domain/app_user.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/home/presentation/pages/home_page.dart';
import 'package:tycoon_board/features/profile/domain/game_stats.dart';
import 'package:tycoon_board/features/profile/presentation/pages/profile_page.dart';
import 'package:tycoon_board/features/profile/presentation/providers/stats_providers.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

import '../../helpers/pump_app.dart';

GameState finished(QuickPlayMode mode, List<int> cash) => GameState(
  setup: GameSetup(mode: mode, rounds: 20, netWorthGoal: null),
  phase: TurnPhase.finished,
  players: [
    for (final (index, amount) in cash.indexed)
      GamePlayer(
        name: 'Player $index',
        isAi: mode == QuickPlayMode.ai && index == 1,
        cash: amount,
      ),
  ],
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding_completed': true});
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('stats', () {
    test('count results against the robot', () {
      var stats = const GameStats();
      expect(stats.winRate, isNull);
      for (final cash in [
        [3000, 1000],
        [500, 2000],
        [700, 700],
        [2500, 100],
      ]) {
        stats = stats.withGame(finished(QuickPlayMode.ai, cash));
      }
      expect(stats.played, 4);
      expect((stats.wins, stats.losses, stats.draws), (2, 1, 1));
      expect(stats.winRate, 0.5);
      expect(stats.bestNetWorth, 3000);
    });

    test('only count games with friends as played', () {
      final stats = const GameStats().withGame(
        finished(QuickPlayMode.twoPlayers, [3000, 1000]),
      );
      expect(stats.played, 1);
      expect(stats.wins, 0);
      expect(stats.winRate, isNull);
      expect(stats.bestNetWorth, isNull);
    });

    test('leave out the solo game', () {
      final stats = const GameStats().withGame(
        finished(QuickPlayMode.onePlayer, [5000]),
      );
      expect(stats.played, 0);
    });
  });

  testWidgets('opens from the home menu and goes back', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Continue with Google');
    await tapText(tester, 'Profile');
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Google account'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('a finished game is saved for this account only', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Continue with Google');
    await tapText(tester, 'Quick Play');
    await tapText(tester, 'Play with AI');
    await tester.tap(find.text('Start Game'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final page = find.byType(GamePage);
    final setup = tester.widget<GamePage>(page).setup;
    final container = ProviderScope.containerOf(tester.element(page));
    // Ends the game with the player ahead.
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    container.read(gameControllerProvider(setup).notifier).state = finished(
      QuickPlayMode.ai,
      [2500, 100],
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Exit');

    // Still there after a restart.
    await pumpApp(tester);
    await tapText(tester, 'Continue with Google');
    await tapText(tester, 'Profile');
    expect(find.text('100%'), findsOneWidget);
    expect(find.text(r'$2,500'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));

    // A guest starts from nothing.
    await pumpApp(tester);
    await tapText(tester, 'Continue as Guest');
    await tapText(tester, 'Profile');
    expect(find.text('Guest account'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
  });

  testWidgets('a long email stays on one line', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const email = 'a.rather.long.address.1234@example.com';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameStatsProvider.overrideWithBuild((_, _) => const GameStats()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const ProfilePage(
            user: AppUser(id: 'a', isGuest: false, email: email),
          ),
        ),
      ),
    );
    final text = find.descendant(
      of: find.byType(Row),
      matching: find.text(email),
    );
    expect(tester.getSize(text).height, lessThan(25));
    expect(tester.getRect(text).right, lessThan(300));
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpApp(tester);
      await tapText(tester, 'Continue as Guest');
      await tapText(tester, 'Profile');
      expect(find.byType(ProfilePage), findsOneWidget);
    });
  }
}
