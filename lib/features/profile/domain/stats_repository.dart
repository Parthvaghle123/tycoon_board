import 'game_stats.dart';

abstract interface class StatsRepository {
  GameStats load(String userId);

  Future<void> save(String userId, GameStats stats);

  Future<void> delete(String userId);
}
