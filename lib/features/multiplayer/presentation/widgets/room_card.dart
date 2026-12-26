import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../quick_play/presentation/widgets/play_badge.dart';

/// Large box with a [picture] above a title strip.
class RoomCard extends StatelessWidget {
  const RoomCard({
    super.key,
    required this.picture,
    required this.title,
    required this.subtitle,
    required this.style,
    required this.height,
    required this.onTap,
  });

  final Widget picture;
  final String title;
  final String subtitle;
  final GameCardStyle style;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GameCard(
      style: style,
      height: height,
      rayOrigin: const Alignment(0, -0.3),
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: FittedBox(child: picture),
            ),
          ),
          Container(
            height: 70,
            padding: const EdgeInsets.fromLTRB(18, 5, 14, 5),
            color: style.edge.withValues(alpha: 0.75),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.headlineMedium?.copyWith(
                            fontSize: 27,
                            height: 1.1,
                            shadows: [
                              Shadow(
                                color: style.edge,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          subtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            height: 1.2,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const PlayBadge(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
