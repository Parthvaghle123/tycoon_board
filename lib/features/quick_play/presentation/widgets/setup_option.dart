import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';

/// One 3D choice tile. The selected one is gold with a check mark.
class SetupOption extends StatelessWidget {
  const SetupOption({
    super.key,
    required this.value,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.picture,
  });

  /// Large text; an infinity sign when null.
  final String? value;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Shown above the text.
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = isSelected ? const Color(0xFF5A2A08) : Colors.white;
    final radius = BorderRadius.circular(16);

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: picture == null ? 72 : 126,
            margin: const EdgeInsets.only(bottom: 5),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isSelected
                    ? const [Color(0xFFFFE27A), Color(0xFFFFAF24)]
                    : const [Color(0xFF4766CC), Color(0xFF2B3F94)],
              ),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFFFFF6D0)
                    : const Color(0xFF6D8AE6),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.buttonEdge
                      : const Color(0xFF18235C),
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                enableFeedback: false,
                onTap: GameSounds.onTap(onTap),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          if (picture case final picture?)
                            SizedBox(height: 54, child: picture),
                          if (value case final value?)
                            Text(
                              value,
                              style: textTheme.headlineMedium?.copyWith(
                                fontSize: 25,
                                height: 1.15,
                                color: color,
                              ),
                            )
                          else
                            Icon(
                              Icons.all_inclusive_rounded,
                              size: 29,
                              color: color,
                            ),
                          Text(
                            label,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 14,
                              height: 1.2,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isSelected)
            const Positioned(
              top: -7,
              right: -5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 24,
                  color: Color(0xFF27A84A),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
