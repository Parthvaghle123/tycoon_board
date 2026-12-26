import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'primary_button.dart';

/// The look of the game's buttons: coloured face, yellow rim and a dark edge
/// below. It moves down by [sink] while pressed. Fills the space it is given.
class RaisedFrame extends StatelessWidget {
  const RaisedFrame({
    super.key,
    required this.child,
    this.style = PrimaryButtonStyle.blue,
    this.radius = 20,
    this.rimWidth = 4,
    this.edge = 6,
    this.shadow = 3,
    this.sink = 0,
  });

  final Widget child;
  final PrimaryButtonStyle style;
  final double radius;
  final double rimWidth;

  /// Heights of the brown edge and of the black shadow below it.
  final double edge;
  final double shadow;
  final double sink;

  static const _duration = Duration(milliseconds: 80);

  @override
  Widget build(BuildContext context) {
    final depth = edge + shadow;

    return AnimatedPadding(
      duration: _duration,
      padding: EdgeInsets.only(top: sink, bottom: depth - sink),
      child: AnimatedContainer(
        duration: _duration,
        padding: EdgeInsets.all(rimWidth),
        decoration: BoxDecoration(
          color: AppColors.buttonRim,
          borderRadius: BorderRadius.circular(radius),
          // Hard-edged shadows, painted in order, form the 3D side.
          boxShadow: [
            BoxShadow(
              color: AppColors.buttonShadow,
              offset: Offset(0, depth - sink),
            ),
            BoxShadow(color: style.edge, offset: Offset(0, edge - sink)),
          ],
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - rimWidth),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.face,
            ),
            border: Border.all(color: style.outline, width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }
}
