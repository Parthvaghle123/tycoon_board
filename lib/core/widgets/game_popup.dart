import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Gold-framed popup with a ribbon title. Show it with [showDialog].
class GamePopup extends StatelessWidget {
  const GamePopup({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
    this.corner,
  });

  static const _ribbonHeight = 54.0;
  static const _edge = 8.0;

  final String title;
  final Widget child;

  /// Shows a close button when set.
  final VoidCallback? onClose;

  /// Shown in the top right corner when there is no close button.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                _buildBody(),
                _buildRibbon(context),
                Positioned(
                  top: 4,
                  right: 0,
                  child: onClose == null
                      ? corner ?? const SizedBox.shrink()
                      : _CloseButton(onPressed: onClose!),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
      padding: const EdgeInsets.fromLTRB(16, _ribbonHeight / 2 + 14, 16, 18),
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

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF7A6B), Color(0xFFD42C36)],
      ),
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: const [
        BoxShadow(color: Color(0xFF7D1220), offset: Offset(0, 4)),
      ],
    ),
    child: IconButton(
      tooltip: 'Close',
      onPressed: onPressed,
      icon: const Icon(Icons.close_rounded, color: Colors.white),
    ),
  );
}
