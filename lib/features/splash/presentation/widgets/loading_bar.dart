import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/player_pawn.dart';

/// Golden bar with a pawn that walks along as it fills.
class LoadingBar extends StatelessWidget {
  const LoadingBar({super.key, required this.progress});

  static const _height = 22.0;
  static const _pawnHeight = 44.0;
  static const _pawnWidth = _pawnHeight * 0.58;

  /// From 0 to 1.
  final double progress;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: _height + _pawnHeight * 0.8,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _height,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1052),
                    borderRadius: BorderRadius.circular(_height),
                    border: Border.all(color: AppColors.buttonRim, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.buttonEdge,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(_height),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF8DF5A5), Color(0xFF1F9E4B)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (width - _pawnWidth) * progress,
                // Stands on the bar.
                bottom: _height - 7,
                child: const PlayerPawn(playerIndex: 0, height: _pawnHeight),
              ),
            ],
          ),
        );
      },
    ),
  );
}
