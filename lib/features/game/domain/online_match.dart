/// What a player can do in a game.
enum MoveType { roll, answer, upgrade, offerItem, trade, leaveAuction, timeOut }

/// One thing a player has done. [value] is the board index for
/// [MoveType.upgrade] and [MoveType.offerItem], the other player for
/// [MoveType.trade], and 1 for yes in [MoveType.answer].
class GameMove {
  const GameMove(this.type, [this.value = 0]);

  final MoveType type;
  final int value;
}

/// A game played on several phones.
///
/// Only the players' moves are shared. Every phone plays all of them in the
/// same order and with the same [seed] for its die, so all show the same game.
abstract interface class OnlineMatch {
  int get seed;

  /// The player who holds this phone.
  int get viewerIndex;

  /// Names of the players in the order of their turns.
  List<String> get names;

  /// All moves so far, again with every new one.
  Stream<List<GameMove>> get moves;

  /// The players who have left the game.
  Stream<Set<int>> get left;

  /// Makes [move] the one at [index]. Does nothing when there already is one.
  Future<void> send(int index, GameMove move);

  Future<void> leave();
}
