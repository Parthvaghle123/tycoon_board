import '../../game/domain/game_state.dart';

/// Results of the finished games of one account.
///
/// Friends share one phone, so nobody knows which of them owns the account.
/// Their games only add to [played]; the rest counts games against the robot.
class GameStats {
  const GameStats({
    this.played = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.bestNetWorth,
  });

  final int played;
  final int wins;
  final int losses;
  final int draws;

  /// The most the player was worth at the end of a game against the robot.
  final int? bestNetWorth;

  /// From 0 to 1, or null before the first game against the robot.
  double? get winRate {
    final total = wins + losses + draws;
    return total == 0 ? null : wins / total;
  }

  /// These stats with the finished [game] added.
  GameStats withGame(GameState game) {
    // The solo game is only for trying things out.
    if (game.players.length < 2) return this;
    if (!game.players.any((player) => player.isAi)) {
      return GameStats(
        played: played + 1,
        wins: wins,
        losses: losses,
        draws: draws,
        bestNetWorth: bestNetWorth,
      );
    }

    final worth = game.players.firstWhere((player) => !player.isAi).netWorth;
    final best = bestNetWorth;
    return GameStats(
      played: played + 1,
      wins: wins + (game.result == GameResult.win ? 1 : 0),
      losses: losses + (game.result == GameResult.lose ? 1 : 0),
      draws: draws + (game.result == GameResult.draw ? 1 : 0),
      bestNetWorth: best == null || worth > best ? worth : best,
    );
  }
}
