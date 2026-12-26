import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/core/storage/shared_preferences_provider.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/core/widgets/primary_button.dart';
import 'package:tycoon_board/features/auth/domain/app_user.dart';
import 'package:tycoon_board/features/auth/presentation/providers/auth_providers.dart';
import 'package:tycoon_board/features/game/domain/online_match.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/widgets/game_dialogs.dart';
import 'package:tycoon_board/features/multiplayer/data/firestore_room_repository.dart';
import 'package:tycoon_board/features/multiplayer/domain/room.dart';
import 'package:tycoon_board/features/multiplayer/presentation/pages/create_room_page.dart';
import 'package:tycoon_board/features/multiplayer/presentation/pages/lobby_page.dart';
import 'package:tycoon_board/features/multiplayer/presentation/pages/multiplayer_page.dart';
import 'package:tycoon_board/features/multiplayer/presentation/providers/room_providers.dart';
import 'package:tycoon_board/features/multiplayer/presentation/widgets/join_room_dialog.dart';

import '../../helpers/fake_firestore.dart';
import '../../helpers/pump_app.dart';

const asha = AppUser(id: 'asha', isGuest: false, displayName: 'Asha');
const ravi = AppUser(id: 'ravi', isGuest: false, displayName: 'Ravi');

void main() {
  late FakeFirestore firestore;
  late FirestoreRoomRepository rooms;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    firestore = FakeFirestore();
    rooms = FirestoreRoomRepository(firestore);
  });

  Future<void> open(WidgetTester tester) async {
    final preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          roomRepositoryProvider.overrideWithValue(rooms),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const MultiplayerPage(user: asha),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> tapCreate(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(PrimaryButton, 'Create Room'));
    await tester.pumpAndSettle();
  }

  Future<Room?> read(WidgetTester tester, String code) =>
      tester.runAsync<Room?>(() => rooms.watch(code).first);

  Future<String> hostedByRavi() =>
      rooms.create(host: ravi, playerCount: 2, rounds: 20, netWorthGoal: 3000);

  Future<void> join(WidgetTester tester, String code) async {
    await tap(tester, 'Join Room');
    await tester.enterText(find.byType(TextField), code);
    await tap(tester, 'Join');
  }

  testWidgets('a created room has the chosen settings', (tester) async {
    await open(tester);
    await tap(tester, 'Create Room');
    expect(find.byType(CreateRoomPage), findsOneWidget);
    await tap(tester, '3');
    await tap(tester, '30');
    await tap(tester, r'$5,000');
    await tapCreate(tester);

    final code = tester.widget<LobbyPage>(find.byType(LobbyPage)).code;
    final room = (await read(tester, code))!;
    expect((room.playerCount, room.rounds, room.netWorthGoal), (3, 30, 5000));
    expect(
      find.bySemanticsLabel('Room code ${code.split('').join(' ')}'),
      findsOneWidget,
    );
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Waiting for a friend…'), findsNWidgets(2));
    // Back leads to the two boxes, not to the settings.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, 'Leave');
    expect(find.byType(MultiplayerPage), findsOneWidget);
    expect(await read(tester, code), isNull);
  });

  testWidgets('the join popup explains what is wrong', (tester) async {
    await open(tester);
    await join(tester, '12a3');
    expect(find.text('Enter all 6 digits.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '000000');
    await tap(tester, 'Join');
    expect(find.textContaining('No room has this code'), findsOneWidget);
    expect(find.byType(JoinRoomDialog), findsOneWidget);
  });

  testWidgets('the game opens when all are ready', (tester) async {
    final code = await hostedByRavi();
    await open(tester);
    await join(tester, code);
    expect(find.byType(JoinRoomDialog), findsNothing);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);

    await tap(tester, 'Ready for Game');
    expect(find.text('Waiting for Ravi…'), findsOneWidget);
    expect(find.byType(GamePage), findsNothing);
    await rooms.setReady(code, 'ravi', isReady: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GamePage), findsOneWidget);
    expect(find.byType(LobbyPage), findsNothing);
    // Ravi has created the room and begins.
    expect(find.text("Ravi's turn"), findsOneWidget);
    expect(find.text('Waiting for their roll'), findsOneWidget);

    await rooms.leave(code, 'ravi');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameOverDialog), findsOneWidget);
    expect(find.text('You win!'), findsOneWidget);
    expect(find.text('Play Again'), findsNothing);
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();
    expect(find.byType(MultiplayerPage), findsOneWidget);
  });

  testWidgets('offers only appear on the phone of the player', (tester) async {
    final code = await hostedByRavi();
    final match = rooms.matchOf((await read(tester, code))!, 'ravi');
    await open(tester);
    await join(tester, code);
    await rooms.setReady(code, 'ravi', isReady: true);
    await tester.tap(find.text('Ready for Game'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GamePage), findsOneWidget);

    await match.send(0, const GameMove(MoveType.roll));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Dialog), findsNothing);
    }
  });

  for (final isHost in [true, false]) {
    testWidgets('leaving the game leads back (host: $isHost)', (tester) async {
      await open(tester);
      final String code;
      if (isHost) {
        await tap(tester, 'Create Room');
        await tapCreate(tester);
        code = tester.widget<LobbyPage>(find.byType(LobbyPage)).code;
        await rooms.join(code, ravi);
      } else {
        code = await hostedByRavi();
        await join(tester, code);
      }
      await rooms.setReady(code, 'ravi', isReady: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ready for Game'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GamePage), findsOneWidget);

      await tester.tap(find.byTooltip('Leave game'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Leave'));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(GamePage), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(MultiplayerPage), findsOneWidget);
      expect((await read(tester, code))!.playerWith('asha')!.hasLeft, isTrue);
    });
  }

  testWidgets('guests are told when the host closes the room', (tester) async {
    final code = await hostedByRavi();
    await open(tester);
    await join(tester, code);
    await rooms.leave(code, 'ravi');
    await tester.pumpAndSettle();
    expect(find.byType(LobbyPage), findsNothing);
    expect(find.text('The host has closed the room.'), findsOneWidget);
  });

  testWidgets('the code can be copied', (tester) async {
    final code = await hostedByRavi();
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await open(tester);
    await join(tester, code);
    await tap(tester, 'Copy Code');
    expect(copied, code);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester);
      await tap(tester, 'Join Room');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tap(tester, 'Create Room');
      await tap(tester, '4');
      await tapCreate(tester);
      expect(find.byType(LobbyPage), findsOneWidget);
    });
  }
}
