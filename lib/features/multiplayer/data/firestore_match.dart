import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../game/domain/online_match.dart';
import '../domain/room.dart';
import '../domain/room_failure.dart';
import '../domain/room_repository.dart';

/// The game of a room. Its moves are in `rooms/{code}/moves/{index}`.
class FirestoreMatch implements OnlineMatch {
  FirestoreMatch({
    required Room room,
    required this._userId,
    required DocumentReference<Map<String, dynamic>> document,
    required this._rooms,
  }) : _code = room.code,
       _moves = document.collection('moves'),
       seed = room.seed,
       viewerIndex = room.playerWith(_userId)!.seat,
       names = [for (final player in room.players) player.name];

  final String _code;
  final String _userId;
  final RoomRepository _rooms;
  final CollectionReference<Map<String, dynamic>> _moves;

  @override
  final int seed;
  @override
  final int viewerIndex;
  @override
  final List<String> names;

  @override
  Stream<List<GameMove>> get moves => _moves
      .orderBy('index')
      .snapshots()
      .map(
        (moves) => [
          for (final move in moves.docs)
            GameMove(
              MoveType.values.byName(move['type'] as String),
              move['value'] as int,
            ),
        ],
      );

  @override
  Stream<Set<int>> get left => _rooms
      .watch(_code)
      .map(
        (room) => {
          for (final player in room?.players ?? const <RoomPlayer>[])
            if (player.hasLeft) player.seat,
        },
      );

  @override
  Future<void> send(int index, GameMove move) =>
      _moves.firestore.runTransaction((transaction) async {
        final document = _moves.doc('$index');
        if ((await transaction.get(document)).exists) return;
        transaction.set(document, {
          'index': index,
          'type': move.type.name,
          'value': move.value,
          'by': _userId,
        });
      }, timeout: const Duration(seconds: 10));

  @override
  Future<void> leave() async {
    try {
      await _rooms.leave(_code, _userId);
    } on RoomFailure catch (failure) {
      // The others then wait for this player's time to run out.
      debugPrint('Leaving the game failed: ${failure.message}');
    }
  }
}
