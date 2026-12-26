import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tycoon_board/features/game/domain/game_setup.dart';
import 'package:tycoon_board/features/game/domain/game_state.dart';
import 'package:tycoon_board/features/game/domain/online_match.dart';
import 'package:tycoon_board/features/game/presentation/providers/game_providers.dart';
import 'package:tycoon_board/features/quick_play/domain/quick_play_mode.dart';

/// What the phones share, each with its own delays.
class _Server {
  _Server(this.playerCount, this.seed) : random = Random(seed);

  final int playerCount;
  final int seed;
  final Random random;
  final moves = <GameMove>[];
  final left = <int>{};
  final _changes = StreamController<void>.broadcast();

  Future<void> delay() =>
      Future.delayed(Duration(milliseconds: 20 + random.nextInt(400)));

  Stream<T> watch<T>(T Function() read) {
    late final StreamController<T> controller;
    StreamSubscription<void>? changes;
    var isWaiting = false;
    Future<void> deliver() async {
      if (isWaiting) return;
      isWaiting = true;
      await delay();
      isWaiting = false;
      if (!controller.isClosed) controller.add(read());
    }

    controller = StreamController<T>(
      onListen: () {
        changes = _changes.stream.listen((_) => deliver());
        deliver();
      },
      onCancel: () {
        changes?.cancel();
        controller.close();
      },
    );
    return controller.stream;
  }
}

class _Match implements OnlineMatch {
  _Match(this.server, this.viewerIndex);

  final _Server server;
  @override
  final int viewerIndex;
  @override
  int get seed => server.seed;
  @override
  List<String> get names => [
    for (var i = 0; i < server.playerCount; i++) 'P$i',
  ];
  @override
  Stream<List<GameMove>> get moves => server.watch(() => [...server.moves]);
  @override
  Stream<Set<int>> get left => server.watch(() => {...server.left});

  @override
  Future<void> send(int index, GameMove move) async {
    await server.delay();
    // Some attempts fail, as with a bad connection.
    if (server.random.nextInt(20) == 0) throw Exception('offline');
    if (index < server.moves.length) return;
    // Would leave a gap.
    if (index > server.moves.length) throw StateError('Move $index is early');
    server.moves.add(move);
    server._changes.add(null);
  }

  @override
  Future<void> leave() async {
    server.left.add(viewerIndex);
    server._changes.add(null);
  }
}

/// One player's phone in an online game.
class _Phone {
  _Phone(this.setup) {
    container.listen(gameControllerProvider(setup), (_, _) {});
  }

  final GameSetup setup;
  final container = ProviderContainer();

  GameState get game => container.read(gameControllerProvider(setup));
  GameController get controller =>
      container.read(gameControllerProvider(setup).notifier);

  /// Does something at random that the game allows this player to do.
  void act(Random random) {
    final game = this.game;
    if (!game.isWaiting || !game.isLocal(game.activeIndex)) return;
    switch (game.phase) {
      case TurnPhase.ready:
        for (final city in game.currentPlayer.cities.keys) {
          if (game.canUpgrade(city)) return controller.upgrade(city);
        }
        controller.roll();
      case TurnPhase.auction:
        final partners = [
          for (var i = 0; i < game.players.length; i++)
            if (game.canTradeWith(i)) i,
        ];
        final cities = game.auctionPlayer.cities.keys.toList();
        if (partners.isNotEmpty) {
          controller.tradeWith(partners.first);
        } else if (game.isHostChoosing ||
            cities.isEmpty ||
            random.nextInt(4) == 0) {
          controller.leaveAuction();
        } else {
          controller.offerItem(cities[random.nextInt(cities.length)]);
        }
      default:
        controller.decide(accept: random.nextInt(5) > 0);
    }
  }
}

/// Everything about [game] that must be the same on all phones.
String _describe(GameState game) => [
  game.phase.name,
  game.round,
  game.currentIndex,
  for (final player in game.players)
    '${player.position} ${player.cash} ${player.jailTurns} '
        '${(player.cities.entries.map((e) => '${e.key}:${e.value}').toList()..sort())}',
].join(' | ');

void main() {
  const modes = {
    2: QuickPlayMode.twoPlayers,
    3: QuickPlayMode.threePlayers,
    4: QuickPlayMode.fourPlayers,
  };

  (_Server, List<_Phone>) start(int count, {int seed = 1}) {
    final server = _Server(count, seed);
    final phones = [
      for (var i = 0; i < count; i++)
        _Phone(
          GameSetup(
            mode: modes[count]!,
            rounds: 20,
            netWorthGoal: 7000,
            match: _Match(server, i),
          ),
        ),
    ];
    for (final phone in phones) {
      addTearDown(phone.container.dispose);
    }
    return (server, phones);
  }

  Future<void> pass(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final count in [2, 3, 4]) {
    for (final seed in [1, 2, 3]) {
      testWidgets('$count phones play the same game (seed $seed)', (
        tester,
      ) async {
        final (_, phones) = start(count, seed: seed);
        final random = Random(seed);
        final seen = <TurnPhase>{};

        for (var i = 0; i < 60000; i++) {
          final phone = phones[random.nextInt(count)];
          if (random.nextInt(3) == 0) phone.act(random);
          seen.add(phone.game.phase);
          await tester.pump(const Duration(milliseconds: 100));
          if (phones.every((p) => p.game.phase == TurnPhase.finished)) break;
        }

        expect(phones.first.game.phase, TurnPhase.finished);
        expect({
          for (final phone in phones) _describe(phone.game),
        }, hasLength(1));
        expect(seen, containsAll([TurnPhase.deciding, TurnPhase.chance]));
        // One has won and the others have lost.
        final results = [for (final phone in phones) phone.game.result];
        if (!results.contains(GameResult.draw)) {
          expect(results.where((r) => r == GameResult.win), hasLength(1));
        }
      });
    }
  }

  testWidgets('everyone sees their own name as You', (tester) async {
    final (_, phones) = start(2);
    expect(phones[0].game.players.map((p) => p.name), ['You', 'P1']);
    expect(phones[1].game.players.map((p) => p.name), ['P0', 'You']);
    await pass(tester, 1);
  });

  testWidgets('nobody can roll for another player', (tester) async {
    final (server, phones) = start(2);
    phones[1].controller.roll();
    await pass(tester, 2);
    expect(phones[1].game.phase, TurnPhase.ready);
    expect(phones[1].game.canRollHere, isFalse);

    phones[0].controller.roll();
    // A second tap while the first is on its way does nothing.
    phones[0].controller.roll();
    await pass(tester, 1);
    phones[0].controller.roll();
    await pass(tester, 1);
    expect(server.moves, hasLength(1));
    expect(phones[1].game.phase, isNot(TurnPhase.ready));
  });

  testWidgets('a turn ends on all phones when the time is up', (tester) async {
    final (_, phones) = start(2);
    await pass(tester, 68);
    expect({for (final phone in phones) phone.game.currentIndex}, {1});
  });

  testWidgets('the others go on when a phone is gone', (tester) async {
    final (_, phones) = start(3);
    phones[0].container.dispose();
    await pass(tester, 60);
    expect(phones[1].game.currentIndex, 0);
    await pass(tester, 16);
    expect(phones[1].game.currentIndex, 1);
    expect(phones[2].game.currentIndex, 1);
  });

  testWidgets('the turns of a player who has left are skipped', (tester) async {
    final (_, phones) = start(3);
    await phones[0].setup.match!.leave();
    await pass(tester, 4);
    expect(phones[1].game.currentIndex, 1);
    expect(phones[1].game.left, {0});
    expect(phones[1].game.phase, TurnPhase.ready);
  });

  testWidgets('the last player who is still there wins', (tester) async {
    final (_, phones) = start(2);
    phones[0].controller.roll();
    await pass(tester, 1);
    await phones[0].setup.match!.leave();
    await pass(tester, 8);
    expect(phones[1].game.phase, TurnPhase.finished);
    expect(phones[1].game.result, GameResult.win);
  });

  testWidgets('a phone that comes back catches up', (tester) async {
    final (server, phones) = start(2);
    final random = Random(5);
    for (var i = 0; i < 1500; i++) {
      phones[i % 2].act(random);
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Lets the running turn come to its end, but no time run out.
    await pass(tester, 8);
    final back = _Phone(
      GameSetup(
        mode: QuickPlayMode.twoPlayers,
        rounds: 20,
        netWorthGoal: 7000,
        match: _Match(server, 0),
      ),
    );
    addTearDown(back.container.dispose);
    await pass(tester, 10);
    expect(_describe(back.game), _describe(phones[1].game));
    expect(phones[1].game.round, greaterThan(2));
  });
}
