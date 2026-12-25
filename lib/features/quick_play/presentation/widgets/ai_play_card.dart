import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/city_scene_painter.dart';
import '../../../../core/widgets/game_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/quick_play_mode.dart';
import 'play_badge.dart';

/// Gold-framed banner for playing against the AI.
class AiPlayCard extends StatelessWidget {
  const AiPlayCard({super.key, required this.height, required this.onTap});

  /// Below this height the robot only fits beside the text.
  static const _minHeightForScene = 230.0;

  static const _shadows = [
    Shadow(color: Color(0xFF2A1070), offset: Offset(0, 2), blurRadius: 1),
  ];

  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GameCard(
      style: GameCardStyle.gold,
      height: height,
      rayOrigin: const Alignment(0.4, 0),
      onTap: onTap,
      child: height >= _minHeightForScene
          ? _buildScene(context)
          : _buildCompact(context),
    );
  }

  /// The robot standing in the city, with the button in front.
  Widget _buildScene(BuildContext context) {
    return CustomPaint(
      painter: const CityScenePainter(),
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Positioned(
              right: 4,
              top: 70,
              bottom: 8,
              width: constraints.maxWidth * 0.68,
              child: _buildRobot(Alignment.bottomRight),
            ),
            Positioned(
              left: 18,
              right: 18,
              top: 12,
              child: _buildText(context, titleSize: 34),
            ),
            Positioned(
              left: 16,
              bottom: 12,
              child: PrimaryButton(
                label: 'Play Now',
                width: 142,
                onPressed: onTap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 14, 6),
      child: Row(
        children: [
          Expanded(
            flex: 52,
            child: _buildText(context, titleSize: 24, maxWidth: 136),
          ),
          Expanded(flex: 48, child: _buildRobot(Alignment.center)),
          const SizedBox(width: 6),
          const PlayBadge(),
        ],
      ),
    );
  }

  Widget _buildRobot(Alignment alignment) => Image.asset(
    AppAssets.onboardingAi,
    alignment: alignment,
    height: double.infinity,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );

  Widget _buildText(
    BuildContext context, {
    required double titleSize,
    double maxWidth = double.infinity,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            QuickPlayMode.ai.title,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: titleSize,
              height: 1.1,
              shadows: _shadows,
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Text(
              QuickPlayMode.ai.description,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                height: 1.2,
                color: Colors.white,
                shadows: _shadows,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
