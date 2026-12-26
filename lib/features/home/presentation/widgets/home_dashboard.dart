import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../auth/domain/app_user.dart';
import '../providers/home_providers.dart';
import 'game_mode_card.dart';
import 'home_header.dart';
import 'home_hero.dart';

class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({
    super.key,
    required this.user,
    required this.onComingSoon,
    required this.onQuickPlay,
    required this.onMultiplayer,
    required this.onProfile,
    required this.onSettings,
  });

  static const _gap = 14.0;

  /// Header and spacing: everything except the banner and the cards.
  static const _fixedHeight = 108.0;

  final AppUser user;

  /// Called with the name of a feature that is not built yet.
  final ValueChanged<String> onComingSoon;
  final VoidCallback onQuickPlay;
  final VoidCallback onMultiplayer;
  final VoidCallback onProfile;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 600.0);
        final available = constraints.maxHeight - _fixedHeight - _gap;
        final cardHeight = (available * 0.27).clamp(112.0, 190.0);
        final heroHeight = (available - cardHeight * 2).clamp(
          200.0,
          width * 0.95,
        );

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: width,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: HomeHeader(
                    user: user,
                    stats: ref.watch(playerStatsProvider),
                    onNotifications: () => onComingSoon('Notifications'),
                  ),
                ),
                Container(
                  width: width,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: HomeHero(height: heroHeight),
                ),
                Container(
                  width: width,
                  padding: const EdgeInsets.all(16),
                  child: _buildCards(cardHeight),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCards(double height) {
    Widget row(Widget left, Widget right) => Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: _gap),
        Expanded(child: right),
      ],
    );

    return Column(
      children: [
        row(
          GameModeCard(
            icon: const Icon3D(
              icon: Icons.bolt_rounded,
              style: GameCardStyle.purple,
            ),
            title: 'Quick Play',
            subtitle: 'Play Instantly',
            style: GameCardStyle.purple,
            height: height,
            onTap: onQuickPlay,
          ),
          GameModeCard(
            icon: const Group3D(style: GameCardStyle.blue),
            title: 'Multiplayer',
            subtitle: 'Play with Friends',
            style: GameCardStyle.blue,
            height: height,
            onTap: onMultiplayer,
          ),
        ),
        const SizedBox(height: _gap),
        row(
          GameModeCard(
            icon: const Icon3D(
              icon: Icons.person_rounded,
              style: GameCardStyle.orange,
            ),
            title: 'Profile',
            subtitle: 'View Your Stats',
            style: GameCardStyle.orange,
            height: height,
            onTap: onProfile,
          ),
          GameModeCard(
            icon: const Icon3D(
              icon: Icons.settings_rounded,
              style: GameCardStyle.green,
            ),
            title: 'Settings',
            subtitle: 'Customize Game',
            style: GameCardStyle.green,
            height: height,
            onTap: onSettings,
          ),
        ),
      ],
    );
  }
}
