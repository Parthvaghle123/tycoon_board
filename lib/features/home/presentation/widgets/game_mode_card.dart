import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';

/// Main menu tile: a large 3D icon above a title strip.
class GameModeCard extends StatelessWidget {
  const GameModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.style,
    required this.height,
    required this.onTap,
  });

  /// The large 3D picture, scaled to fit.
  final Widget icon;
  final String title;
  final String subtitle;
  final GameCardStyle style;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameCard(
    style: style,
    height: height,
    // Behind the icon, which sits above the title strip.
    rayOrigin: const Alignment(0, -0.28),
    onTap: onTap,
    child: _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: FittedBox(child: icon),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 5),
          color: style.edge.withValues(alpha: 0.6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    height: 1.1,
                    shadows: [
                      Shadow(color: style.edge, offset: const Offset(0, 1.5)),
                    ],
                  ),
                ),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
