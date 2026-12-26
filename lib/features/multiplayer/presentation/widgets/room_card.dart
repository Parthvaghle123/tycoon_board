import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../quick_play/presentation/widgets/split_card.dart';

/// Box of the multiplayer page: a [picture] beside a title and subtitle.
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

    return SplitCard(
      style: style,
      height: height,
      onTap: onTap,
      // Keeps clear of the slanted line.
      picture: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Center(child: FittedBox(child: picture)),
      ),
      details: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 26,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(
                height: 1.25,
                color: style.rim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
