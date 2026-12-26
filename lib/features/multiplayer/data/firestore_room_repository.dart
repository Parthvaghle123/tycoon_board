import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../auth/domain/app_user.dart';
import '../../game/domain/online_match.dart';
import '../domain/room.dart';
import '../domain/room_failure.dart';
import '../domain/room_repository.dart';
import 'firestore_match.dart';

/// Keeps every room in `rooms/{code}` and its game's moves below it.
class FirestoreRoomRepository implements RoomRepository {
  FirestoreRoomRepository(this._firestore, {Random? random})
    : _random = random ?? Random.secure();

  static const _timeout = Duration(seconds: 12);

  /// With 900,000 codes, even the second try is rare.
  static const _codeAttempts = 6;

  final FirebaseFirestore _firestore;
  final Random _random;

  DocumentReference<Map<String, dynamic>> _room(String code) =>
      _firestore.collection('rooms').doc(code);

  @override
  Future<String> create({
    required AppUser host,
    required int playerCount,
    required int? rounds,
    required int netWorthGoal,
  }) => _guard(() async {
    for (var attempt = 0; attempt < _codeAttempts; attempt++) {
      final code = '${100000 + _random.nextInt(900000)}';
      final isMine = await _change(code, (transaction, room) {
        // Another room has this code.
        if (room != null) return false;
        transaction.set(_room(code), {
          'hostId': host.id,
          'playerCount': playerCount,
          'rounds': rounds,
          'netWorthGoal': netWorthGoal,
          'seed': _random.nextInt(1 << 32),
          'createdAt': FieldValue.serverTimestamp(),
          'players': {host.id: _playerData(host, 0)},
        });
        return true;
      });
      if (isMine) return code;
    }
    throw const RoomFailure('No free room code found. Please try again.');
  });

  @override
  Future<void> join(String code, AppUser user) => _guard(
    () => _change(code, (transaction, room) {
      if (room == null) {
        throw const RoomFailure('No room has this code. Please check it.');
      }
      if (room.playerWith(user.id) case final player?) {
        if (player.hasLeft) {
          throw const RoomFailure('You have already left this game.');
        }
        return;
      }
      if (room.isFull) throw const RoomFailure('This room is already full.');

      var seat = 0;
      while (room.playerAt(seat) != null) {
        seat++;
      }
      transaction.update(_room(code), {
        'players.${user.id}': _playerData(user, seat),
      });
    }),
  );

  @override
  Stream<Room?> watch(String code) =>
      _room(code)
          .snapshots(includeMetadataChanges: true)
          // What this phone remembers may be from before the user has joined.
          .where((room) => !room.metadata.isFromCache)
          .map(_roomFrom);

  @override
  Future<void> setReady(String code, String userId, {required bool isReady}) =>
      _guard(
        () => _change(code, (transaction, room) {
          if (room?.playerWith(userId) == null) {
            throw const RoomFailure('This room is closed.');
          }
          // Nobody can stop a game that has started.
          if (room!.isStarted) return;
          transaction.update(_room(code), {'players.$userId.isReady': isReady});
        }),
      );

  @override
  Future<void> leave(String code, String userId) => _guard(
    () => _change(code, (transaction, room) {
      if (room?.playerWith(userId) == null) return;
      if (room!.isStarted) {
        transaction.update(_room(code), {'players.$userId.hasLeft': true});
      } else if (room.hostId == userId) {
        transaction.delete(_room(code));
      } else {
        transaction.update(_room(code), {
          'players.$userId': FieldValue.delete(),
        });
      }
    }),
  );

  @override
  OnlineMatch matchOf(Room room, String userId) => FirestoreMatch(
    room: room,
    userId: userId,
    document: _room(room.code),
    rooms: this,
  );

  /// Reads the room and changes it in one step, so that players who do
  /// something at the same moment cannot undo each other's changes.
  Future<T> _change<T>(
    String code,
    T Function(Transaction transaction, Room? room) body,
  ) => _firestore.runTransaction(
    (transaction) async =>
        body(transaction, _roomFrom(await transaction.get(_room(code)))),
    timeout: _timeout,
  );

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseException catch (e) {
      debugPrint('Room failed: $e');
      throw RoomFailure(switch (e.code) {
        'permission-denied' =>
          'Online play is not available. Please try again later.',
        _ => 'No connection. Check your internet and try again.',
      });
    } on TimeoutException {
      throw const RoomFailure(
        'No connection. Check your internet and try again.',
      );
    }
  }

  static Map<String, Object?> _playerData(AppUser user, int seat) => {
    // Never the email: the other players see this.
    'name': user.isGuest ? null : user.displayName,
    'seat': seat,
    'isReady': false,
    'hasLeft': false,
  };

  static Room? _roomFrom(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    if (data == null) return null;
    final players = [
      for (final MapEntry(key: id, value: player)
          in (data['players'] as Map<String, dynamic>).entries)
        RoomPlayer(
          id: id,
          name:
              player['name'] as String? ??
              'Guest ${(player['seat'] as int) + 1}',
          seat: player['seat'] as int,
          isReady: player['isReady'] as bool,
          hasLeft: player['hasLeft'] as bool,
        ),
    ]..sort((a, b) => a.seat.compareTo(b.seat));
    return Room(
      code: document.id,
      hostId: data['hostId'] as String,
      playerCount: data['playerCount'] as int,
      rounds: data['rounds'] as int?,
      netWorthGoal: data['netWorthGoal'] as int,
      seed: data['seed'] as int,
      players: players,
    );
  }
}
