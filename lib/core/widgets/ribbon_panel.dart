import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Gold-framed panel with a 3D edge and its [title] on a ribbon at the top.
class RibbonPanel extends StatelessWidget {
  const RibbonPanel({
    super.key,
    required this.title,
    required this.child,
    this.isCompact = false,
  });

  /// How far the ribbon stands out above the frame.
  static const overhang = _ribbonHeight / 2;

  static const _ribbonHeight = 54.0;
  static const _edge = 8.0;

  final String title;
  final Widget child;

  /// Leaves less room above and below the [child].
  final bool isCompact;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [_buildBody(), _buildRibbon(context)],
  );

  Widget _buildBody() => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(6, _ribbonHeight / 2, 6, _edge),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.buttonRim,
      borderRadius: BorderRadius.circular(30),
      boxShadow: const [
        BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, _edge)),
      ],
    ),
    child: Container(
      padding: EdgeInsets.fromLTRB(
        16,
        _ribbonHeight / 2 + (isCompact ? 3 : 14),
        16,
        isCompact ? 10 : 18,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const RadialGradient(
          center: Alignment(0, -0.7),
          radius: 1.2,
          colors: [Color(0xFF4A35B0), Color(0xFF1B1D57)],
        ),
      ),
      child: child,
    ),
  );

  Widget _buildRibbon(BuildContext context) => Container(
    height: _ribbonHeight - 5,
    constraints: const BoxConstraints(minWidth: 190),
    margin: const EdgeInsets.symmetric(horizontal: 56),
    padding: const EdgeInsets.symmetric(horizontal: 22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFDF70), AppColors.goldDark],
      ),
      border: Border.all(color: const Color(0xFFFFF0B8), width: 2),
      boxShadow: const [
        BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, 5)),
      ],
    ),
    child: Center(
      widthFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontSize: 24, color: const Color(0xFF5A2A08)),
        ),
      ),
    ),
  );
}
