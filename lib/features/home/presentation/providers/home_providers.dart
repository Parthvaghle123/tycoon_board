import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/player_stats.dart';

/// TODO: Sample values from the design. Replace with the player's real data
/// once it is stored in the backend.
final playerStatsProvider = Provider<PlayerStats>((ref) {
  final isGuest = ref.watch(authStateProvider).value?.isGuest ?? true;
  return PlayerStats(isPro: !isGuest, hasUnreadNotifications: true);
});
