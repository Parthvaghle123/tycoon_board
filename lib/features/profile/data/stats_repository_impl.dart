import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/game_stats.dart';
import '../domain/stats_repository.dart';

/// Keeps the stats of every account on this phone.
class StatsRepositoryImpl implements StatsRepository {
  const StatsRepositoryImpl(this._preferences);

  final SharedPreferencesWithCache _preferences;

  static String _key(String userId) => 'game_stats_$userId';

  @override
  GameStats load(String userId) {
    final saved = _preferences.getString(_key(userId));
    if (saved == null) return const GameStats();

    final json = jsonDecode(saved) as Map<String, dynamic>;
    return GameStats(
      played: json['played'] as int,
      wins: json['wins'] as int,
      losses: json['losses'] as int,
      draws: json['draws'] as int,
      bestNetWorth: json['bestNetWorth'] as int?,
    );
  }

  @override
  Future<void> save(String userId, GameStats stats) => _preferences.setString(
    _key(userId),
    jsonEncode({
      'played': stats.played,
      'wins': stats.wins,
      'losses': stats.losses,
      'draws': stats.draws,
      'bestNetWorth': stats.bestNetWorth,
    }),
  );

  @override
  Future<void> delete(String userId) => _preferences.remove(_key(userId));
}
