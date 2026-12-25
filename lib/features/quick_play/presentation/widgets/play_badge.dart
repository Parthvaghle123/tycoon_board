import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Small gold 3D "play" symbol. Decorative: the whole card is tappable.
class PlayBadge extends StatelessWidget {
  const PlayBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 42,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFF0B8), width: 1.5),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE07A), Color(0xFFFFB52B)],
        ),
        boxShadow: const [
          BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, 4)),
        ],
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        size: 32,
        color: Color(0xFF7A3A08),
      ),
    );
  }
}
