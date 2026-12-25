import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Colours of a [PrimaryButton].
enum PrimaryButtonStyle {
  blue(
    face: [AppColors.buttonFaceLight, AppColors.buttonFace],
    outline: AppColors.buttonOutline,
    edge: AppColors.buttonEdge,
  ),

  /// For buying.
  green(
    face: [Color(0xFF6FE08A), Color(0xFF1F9E4B)],
    outline: Color(0xFF0D6A2E),
    edge: Color(0xFF0F5A2A),
  ),

  /// For leaving or giving something up.
  red(
    face: [Color(0xFFFF7D70), Color(0xFFDB2F3B)],
    outline: Color(0xFF8E1626),
    edge: Color(0xFF8A1A22),
  );

  const PrimaryButtonStyle({
    required this.face,
    required this.outline,
    required this.edge,
  });

  final List<Color> face;
  final Color outline;
  final Color edge;
}

/// Chunky 3D game button: coloured face, yellow rim and a dark edge that the
/// button sinks into while pressed. Animates when its [width] changes.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width = double.infinity,
    this.icon,
    this.style = PrimaryButtonStyle.blue,
  });

  /// Height of the raised part, without the edge and shadow below it.
  static const faceHeight = 56.0;

  /// Space the brown edge and black shadow take up below the face.
  static const depth = _edge + _shadow;

  static const _edge = 6.0;
  static const _shadow = 3.0;

  final String label;
  final VoidCallback? onPressed;
  final double width;
  final IconData? icon;
  final PrimaryButtonStyle style;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  static const _pressDistance = 4.0;
  static const _outerRadius = 20.0;
  static const _rimWidth = 4.0;

  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final sink = _pressed ? _pressDistance : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: widget.width,
      height: PrimaryButton.faceHeight + PrimaryButton.depth,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 80),
        padding: EdgeInsets.only(top: sink, bottom: PrimaryButton.depth - sink),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: const EdgeInsets.all(_rimWidth),
          decoration: BoxDecoration(
            color: AppColors.buttonRim,
            borderRadius: BorderRadius.circular(_outerRadius),
            // Hard-edged shadows, painted in order, form the 3D side.
            boxShadow: [
              BoxShadow(
                color: AppColors.buttonShadow,
                offset: Offset(0, PrimaryButton.depth - sink),
              ),
              BoxShadow(
                color: widget.style.edge,
                offset: Offset(0, PrimaryButton._edge - sink),
              ),
            ],
          ),
          child: _buildFace(context),
        ),
      ),
    );
  }

  Widget _buildFace(BuildContext context) {
    final radius = BorderRadius.circular(_outerRadius - _rimWidth);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: widget.style.face,
        ),
        border: Border.all(color: widget.style.outline, width: 1.5),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onPressed,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _buildLabel(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(BuildContext context) {
    final shadows = [
      Shadow(color: widget.style.outline, offset: const Offset(0, 1.5)),
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            fontVariations: const [FontVariation.weight(700)],
            shadows: shadows,
          ),
        ),
        if (widget.icon != null) ...[
          const SizedBox(width: 8),
          Icon(widget.icon, color: Colors.white, size: 24, shadows: shadows),
        ],
      ],
    );
  }
}
