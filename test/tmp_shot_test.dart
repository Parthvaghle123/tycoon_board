import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tycoon_board/core/theme/app_theme.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/presentation/pages/game_page.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/game/presentation/widgets/game_board.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

class _G extends GameController {
  _G(super.setup, this.owned);
  final bool owned;
  @override
  GameState build() {
    final g = super.build();
    if (!owned) return g;
    return g.copyWith(players: [
      g.players[0].copyWith(position: 5, cities: {1: 0, 2: 2, 4: 0, 10: 1, 26: 3, 27: 0}),
      g.players[1].copyWith(position: 23, cities: {8: 0, 16: 0, 18: 0, 23: 1}),
    ]);
  }
}

void main() {
  for (final (name, owned, drag) in [
    ('start', false, Offset.zero),
    ('owned', true, Offset.zero),
    ('turned', true, const Offset(120, -60)),
    ('flat', true, const Offset(0, 160)),
    ('back', false, const Offset(500, -40)),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(1220, 2712);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        final l = FontLoader('Baloo2')..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
        await l.load();
        final m = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await m.load();
      });
      final setup = GameSetup(mode: QuickPlayMode.twoPlayers, rounds: 20, netWorthGoal: 3000);
      final key = GlobalKey();
      await tester.pumpWidget(ProviderScope(
        overrides: [gameControllerProvider.overrideWith2((s) => _G(s, owned))],
        child: RepaintBoundary(key: key, child: MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.dark, home: GamePage(setup: setup))),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 1500));
      if (drag != Offset.zero) {
        await tester.timedDrag(find.byType(GameBoard), drag, const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 3);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/private/tmp/claude-501/s/510068491433/scratchpad/${Platform.environment['TAG'] ?? 'x'}_$name.png').writeAsBytesSync(d!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
    });
  }
}
