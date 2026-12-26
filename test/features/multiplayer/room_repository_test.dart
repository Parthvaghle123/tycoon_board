import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tycoon_board/features/auth/domain/app_user.dart';
import 'package:tycoon_board/features/game/domain/online_match.dart';
import 'package:tycoon_board/features/multiplayer/data/firestore_room_repository.dart';
import 'package:tycoon_board/features/multiplayer/domain/room.dart';
import 'package:tycoon_board/features/multiplayer/domain/room_failure.dart';

import '../../helpers/fake_firestore.dart';

const asha = AppUser(
  id: 'asha',
  isGuest: false,
  displayName: 'Asha',
  email: 'asha@example.com',
);
const ravi = AppUser(id: 'ravi', isGuest: false, displayName: 'Ravi');
const guest = AppUser(id: 'guest', isGuest: true);

void main() {
  late FakeFirestore firestore;
  late FirestoreRoomRepository rooms;
  setUp(() {
    firestore = FakeFirestore();
    rooms = FirestoreRoomRepository(firestore);
  });

  Future<String> create({int playerCount = 2}) => rooms.create(
    host: asha,
    playerCount: playerCount,
    rounds: null,
    netWorthGoal: 5000,
  );
  Future<Room?> read(String code) => rooms.watch(code).first;
  Matcher fails(String text) => throwsA(
    isA<RoomFailure>().having((e) => e.message, 'message', contains(text)),
  );

  test('a new room has a six-digit code, the settings and its host', () async {
    final code = await create(playerCount: 3);
    expect(code, matches(r'^\d{6}$'));
    final room = (await read(code))!;
    expect(room.playerCount, 3);
    expect(room.rounds, isNull);
    expect(room.netWorthGoal, 5000);
    expect(room.players.single.name, 'Asha');
    expect(room.isStarted, isFalse);
  });

  test('two rooms never get the same code', () async {
    // Both would choose the same code first.
    final first = await FirestoreRoomRepository(
      firestore,
      random: Random(1),
    ).create(host: asha, playerCount: 2, rounds: 20, netWorthGoal: 3000);
    final second = await FirestoreRoomRepository(
      firestore,
      random: Random(1),
    ).create(host: ravi, playerCount: 2, rounds: 20, netWorthGoal: 3000);
    expect(second, isNot(first));
    expect((await read(first))!.hostId, 'asha');
  });

  test('the other players cannot see an email', () async {
    final code = await create();
    final data = await firestore.collection('rooms').doc(code).get();
    expect('${data.data()}', isNot(contains('example.com')));
  });

  test('friends take the free seats until the room is full', () async {
    final code = await create(playerCount: 3);
    await rooms.join(code, ravi);
    await rooms.join(code, guest);
    await rooms.join(code, ravi);
    expect((await read(code))!.players.map((p) => p.name), [
      'Asha',
      'Ravi',
      'Guest 3',
    ]);
    await expectLater(
      rooms.join(code, const AppUser(id: 'x', isGuest: true)),
      fails('full'),
    );

    await rooms.leave(code, 'ravi');
    await rooms.join(code, const AppUser(id: 'x', isGuest: true));
    expect((await read(code))!.playerWith('x')!.seat, 1);
  });

  test('a wrong code is refused', () async {
    await expectLater(rooms.join('000000', ravi), fails('No room'));
  });

  test('the game starts once everyone is there and ready', () async {
    final code = await create();
    await rooms.setReady(code, 'asha', isReady: true);
    expect((await read(code))!.isStarted, isFalse);
    await rooms.join(code, ravi);
    expect((await read(code))!.isStarted, isFalse);
    await rooms.setReady(code, 'ravi', isReady: true);
    expect((await read(code))!.isStarted, isTrue);

    // It then goes on, also when somebody leaves.
    await rooms.setReady(code, 'ravi', isReady: false);
    await rooms.leave(code, 'asha');
    final room = (await read(code))!;
    expect(room.isStarted, isTrue);
    expect(room.playerWith('asha')!.hasLeft, isTrue);
    await expectLater(rooms.join(code, asha), fails('already left'));
  });

  test('the room closes when its host leaves the lobby', () async {
    final code = await create();
    await rooms.join(code, ravi);
    await rooms.leave(code, 'asha');
    expect(await read(code), isNull);
    await expectLater(
      rooms.setReady(code, 'ravi', isReady: true),
      fails('closed'),
    );
  });

  test('moves reach the other phone once and in order', () async {
    final code = await create();
    await rooms.join(code, ravi);
    final room = (await read(code))!;
    final first = rooms.matchOf(room, 'asha');
    final second = rooms.matchOf(room, 'ravi');
    expect((first.viewerIndex, second.viewerIndex), (0, 1));
    expect(first.seed, second.seed);

    await first.send(0, const GameMove(MoveType.roll));
    await first.send(1, const GameMove(MoveType.answer, 1));
    // Comes too late: there already is a move at this place.
    await second.send(1, const GameMove(MoveType.timeOut));
    final moves = await second.moves.first;
    expect(moves.map((move) => (move.type, move.value)), [
      (MoveType.roll, 0),
      (MoveType.answer, 1),
    ]);
  });
}
