import '../../quick_play/domain/quick_play_mode.dart';

/// What the players chose before the game. [rounds] is null when
/// unlimited, and [netWorthGoal] when there is no goal.
typedef GameSetup = ({QuickPlayMode mode, int? rounds, int? netWorthGoal});

const roundOptions = <int?>[20, 30, null];
const netWorthGoalOptions = [3000, 5000, 7000];
