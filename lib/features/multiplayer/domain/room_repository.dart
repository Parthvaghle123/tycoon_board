import '../../auth/domain/app_user.dart';
import '../../game/domain/online_match.dart';
import 'room.dart';

/// Rooms that players on different phones share. All changes throw a
/// [RoomFailure] when they do not work.
abstract interface class RoomRepository {
  /// Opens a room with [host] in it and returns its code.
  Future<String> create({
    required AppUser host,
    required int playerCount,
    required int? rounds,
    required int netWorthGoal,
  });

  /// Gives [user] a seat. Those who already have one keep it.
  Future<void> join(String code, AppUser user);

  /// The room with every change to it, and null once it is closed.
  Stream<Room?> watch(String code);

  Future<void> setReady(String code, String userId, {required bool isReady});

  /// Frees the seat of a player. The room closes when it is the host's.
  Future<void> leave(String code, String userId);

  /// The game of a started [room], played on this phone by [userId].
  OnlineMatch matchOf(Room room, String userId);
}
