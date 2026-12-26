import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../game/domain/game_state.dart';
import '../../data/stats_repository_impl.dart';
import '../../domain/game_stats.dart';
import '../../domain/stats_repository.dart';

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => StatsRepositoryImpl(ref.watch(sharedPreferencesProvider)),
);

/// Stats of the signed-in player.
final gameStatsProvider = NotifierProvider<GameStatsNotifier, GameStats>(
  GameStatsNotifier.new,
);

class GameStatsNotifier extends Notifier<GameStats> {
  String? _userId;

  @override
  GameStats build() {
    final userId = _userId = ref.watch(
      authStateProvider.select((user) => user.value?.id),
    );
    return userId == null
        ? const GameStats()
        : ref.watch(statsRepositoryProvider).load(userId);
  }

  /// Adds a finished [game].
  Future<void> record(GameState game) async {
    state = state.withGame(game);
    if (_userId case final userId?) {
      await ref.read(statsRepositoryProvider).save(userId, state);
    }
  }
}
