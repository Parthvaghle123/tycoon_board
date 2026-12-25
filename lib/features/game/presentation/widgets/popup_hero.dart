import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';

/// Gold-framed picture at the top of a game popup, with [amount] on a price
/// tag that hangs over its lower edge.
class PopupHero extends StatelessWidget {
  const PopupHero({
    super.key,
    required this.background,
    required this.amount,
    required this.child,
    this.foreground,
  });

  static const _tagHeight = 42.0;

  final CustomPainter background;
  final CustomPainter? foreground;
  final int amount;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Leaves room for the buttons on short screens.
    final sceneHeight = MediaQuery.sizeOf(context).height < 640 ? 84.0 : 142.0;

    return SizedBox(
      height: sceneHeight + _tagHeight / 2 + 4,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            height: sceneHeight,
            clipBehavior: Clip.antiAlias,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.buttonRim, width: 3),
            ),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
            child: CustomPaint(
              painter: background,
              foregroundPainter: foreground,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 24),
                child: child,
              ),
            ),
          ),
          Positioned(bottom: 4, child: _buildTag(context)),
        ],
      ),
    );
  }

  Widget _buildTag(BuildContext context) => Container(
    height: _tagHeight,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_tagHeight),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFFFE9AE)],
      ),
      border: Border.all(color: AppColors.goldDark, width: 2.5),
      boxShadow: const [
        BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, 4)),
      ],
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        formatMoney(amount),
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontSize: 26,
          height: 1.1,
          color: const Color(0xFF5A2A08),
        ),
      ),
    ),
  );
}
