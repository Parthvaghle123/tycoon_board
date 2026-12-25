import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    required this.onSettings,
  });

  static const _quickPlay = GameModeStyle(
    rim: Color(0xFFC9A4FF),
    face: [Color(0xFFA56BFF), Color(0xFF5B26CC)],
    edge: Color(0xFF361385),
    icon: [Color(0xFFFFF0A6), Color(0xFFFFB21E)],
  );
  static const _multiplayer = GameModeStyle(
    rim: Color(0xFF9CD0FF),
    face: [Color(0xFF4FA8FF), Color(0xFF1754BD)],
    edge: Color(0xFF0B3379),
    icon: [Colors.white, Color(0xFFA9D6FF)],
  );
  static const _profile = GameModeStyle(
    rim: Color(0xFFFFD09A),
    face: [Color(0xFFFFA64D), Color(0xFFD65212)],
    edge: Color(0xFF8A3208),
    icon: [Colors.white, Color(0xFFFFD9A8)],
  );
  static const _settings = GameModeStyle(
    rim: Color(0xFF9DEBD6),
    face: [Color(0xFF38C9A7), Color(0xFF0C7D70)],
    edge: Color(0xFF064C48),
    icon: [Colors.white, Color(0xFFB4F0E0)],
  );

  static const _gap = 14.0;

  /// Header and spacing: everything except the banner and the cards.
  static const _fixedHeight = 108.0;

  final AppUser user;

  /// Called with the name of a feature that is not built yet.
  final ValueChanged<String> onComingSoon;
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
            icon: Icons.bolt_rounded,
            title: 'Quick Play',
            subtitle: 'Play Instantly',
            style: _quickPlay,
            height: height,
            onTap: () => onComingSoon('Quick Play'),
          ),
          GameModeCard(
            icon: Icons.groups_rounded,
            title: 'Multiplayer',
            subtitle: 'Play with Friends',
            style: _multiplayer,
            height: height,
            onTap: () => onComingSoon('Multiplayer'),
          ),
        ),
        const SizedBox(height: _gap),
        row(
          GameModeCard(
            icon: Icons.person_rounded,
            title: 'Profile',
            subtitle: 'View Your Stats',
            style: _profile,
            height: height,
            onTap: () => onComingSoon('Profile'),
          ),
          GameModeCard(
            icon: Icons.settings_rounded,
            title: 'Settings',
            subtitle: 'Customize Game',
            style: _settings,
            height: height,
            onTap: onSettings,
          ),
        ),
      ],
    );
  }
}
