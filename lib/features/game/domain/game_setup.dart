import '../../quick_play/domain/quick_play_mode.dart';
import 'online_match.dart';

/// What the players chose before the game.
class GameSetup {
  const GameSetup({
    required this.mode,
    required this.rounds,
    required this.netWorthGoal,
    this.match,
  });

  final QuickPlayMode mode;

  /// Null when unlimited.
  final int? rounds;

  /// Null when there is no goal.
  final int? netWorthGoal;

  /// Set when the players each have their own phone.
  final OnlineMatch? match;

  @override
  bool operator ==(Object other) =>
      other is GameSetup &&
      other.mode == mode &&
      other.rounds == rounds &&
      other.netWorthGoal == netWorthGoal &&
      other.match == match;

  @override
  int get hashCode => Object.hash(mode, rounds, netWorthGoal, match);
}

const roundOptions = <int?>[20, 30, null];
const netWorthGoalOptions = [3000, 5000, 7000];
