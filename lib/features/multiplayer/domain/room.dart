class RoomPlayer {
  const RoomPlayer({
    required this.id,
    required this.name,
    required this.seat,
    this.isReady = false,
    this.hasLeft = false,
  });

  final String id;
  final String name;

  /// The place in the order of turns, from 0.
  final int seat;
  final bool isReady;

  /// Whether they have left after the game had started.
  final bool hasLeft;
}

/// A game that friends join with its [code].
class Room {
  const Room({
    required this.code,
    required this.hostId,
    required this.playerCount,
    required this.rounds,
    required this.netWorthGoal,
    required this.seed,
    required this.players,
  });

  static const codeLength = 6;

  /// [codeLength] digits.
  final String code;

  /// The player who has created the room. It closes when they leave the lobby.
  final String hostId;

  /// How many players the game needs.
  final int playerCount;

  /// Null when unlimited.
  final int? rounds;
  final int netWorthGoal;
  final int seed;

  /// Everyone who has joined, in the order of their seats.
  final List<RoomPlayer> players;

  bool get isFull => players.length >= playerCount;

  /// The game starts as soon as everyone is there and ready.
  bool get isStarted => isFull && players.every((player) => player.isReady);

  RoomPlayer? playerWith(String id) =>
      players.where((player) => player.id == id).firstOrNull;

  RoomPlayer? playerAt(int seat) =>
      players.where((player) => player.seat == seat).firstOrNull;
}
