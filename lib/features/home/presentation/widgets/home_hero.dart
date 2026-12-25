import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/city_scene_painter.dart';

/// Gold-framed banner with the game board standing in a city at dusk.
class HomeHero extends StatelessWidget {
  const HomeHero({super.key, required this.height});

  static const _edge = 6.0;
  static const _rim = 4.0;
  static const _radius = 28.0;

  /// Total height, including the 3D edge.
  final double height;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: height - _edge,
      margin: const EdgeInsets.only(bottom: _edge),
      padding: const EdgeInsets.all(_rim),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9A0), AppColors.buttonRim, AppColors.goldDark],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 18,
            offset: const Offset(0, 14),
          ),
          const BoxShadow(
            color: AppColors.buttonEdge,
            offset: Offset(0, _edge),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius - _rim),
        child: CustomPaint(
          painter: const CityScenePainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              children: [
                Text(
                  'Tycoon Board',
                  style: textTheme.headlineMedium?.copyWith(
                    height: 1.1,
                    shadows: const [
                      Shadow(color: Color(0x99160A45), offset: Offset(0, 2)),
                    ],
                  ),
                ),
                Text(
                  'Buy Properties • Build • Trade • Win',
                  style: textTheme.bodySmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Image.asset(
                    AppAssets.onboardingBoard,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
