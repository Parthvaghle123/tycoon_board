import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/game_sounds.dart';
import '../theme/app_colors.dart';

/// The colours of one [GameCard].
class GameCardStyle {
  const GameCardStyle({
    required this.rim,
    required this.face,
    required this.edge,
    required this.icon,
  });

  /// Gold frame that sets the main card of a page apart.
  static const gold = GameCardStyle(
    rim: AppColors.buttonRim,
    face: [Color(0xFF9C6BFF), Color(0xFF3F1FA8)],
    edge: AppColors.buttonEdge,
    icon: [Color(0xFFFFF0A6), Color(0xFFFFB21E)],
  );
  static const purple = GameCardStyle(
    rim: Color(0xFFC9A4FF),
    face: [Color(0xFFA56BFF), Color(0xFF5B26CC)],
    edge: Color(0xFF361385),
    icon: [Color(0xFFFFF0A6), Color(0xFFFFB21E)],
  );
  static const blue = GameCardStyle(
    rim: Color(0xFF9CD0FF),
    face: [Color(0xFF4FA8FF), Color(0xFF1754BD)],
    edge: Color(0xFF0B3379),
    icon: [Colors.white, Color(0xFFA9D6FF)],
  );
  static const orange = GameCardStyle(
    rim: Color(0xFFFFD09A),
    face: [Color(0xFFFFA64D), Color(0xFFD65212)],
    edge: Color(0xFF8A3208),
    icon: [Colors.white, Color(0xFFFFD9A8)],
  );
  static const green = GameCardStyle(
    rim: Color(0xFF9DEBD6),
    face: [Color(0xFF38C9A7), Color(0xFF0C7D70)],
    edge: Color(0xFF064C48),
    icon: [Colors.white, Color(0xFFB4F0E0)],
  );

  final Color rim;

  /// Gradient of the card, from the lit centre outwards.
  final List<Color> face;

  /// Dark shade of the card's 3D side and the icon's side.
  final Color edge;

  /// Gradient of the icon, top to bottom.
  final List<Color> icon;
}

/// Tappable game tile: light rays inside a rim with a 3D edge that the tile
/// sinks into while pressed.
class GameCard extends StatefulWidget {
  const GameCard({
    super.key,
    required this.style,
    required this.height,
    required this.onTap,
    required this.child,
    this.rayOrigin = Alignment.center,
  });

  final GameCardStyle style;

  /// Total height, including the 3D edge.
  final double height;
  final VoidCallback onTap;
  final Widget child;

  /// Where the light rays start, normally behind the card's picture.
  final Alignment rayOrigin;

  @override
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  static const _edge = 7.0;
  static const _pressDistance = 5.0;
  static const _rim = 3.0;
  static const _radius = 24.0;

  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final sink = _pressed ? _pressDistance : 0.0;

    return SizedBox(
      height: widget.height,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 80),
        padding: EdgeInsets.only(top: sink, bottom: _edge - sink),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: const EdgeInsets.all(_rim),
          decoration: BoxDecoration(
            color: style.rim,
            borderRadius: BorderRadius.circular(_radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: Offset(0, 12 - sink),
              ),
              BoxShadow(color: style.edge, offset: Offset(0, _edge - sink)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius - _rim),
            child: CustomPaint(
              painter: _RaysPainter(style.face, widget.rayOrigin),
              child: Material(
                type: MaterialType.transparency,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    enableFeedback: false,
                    onTap: GameSounds.onTap(widget.onTap),
                    onHighlightChanged: (value) =>
                        setState(() => _pressed = value),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A glyph with a gradient front and stacked copies below it as its side.
class Icon3D extends StatelessWidget {
  const Icon3D({
    super.key,
    required this.icon,
    required this.style,
    this.size = 96,
  });

  static const _depth = 6;

  final IconData icon;
  final GameCardStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _depth + 0.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = _depth; i > 0; i--)
            Transform.translate(
              offset: Offset(0, i.toDouble()),
              child: Icon(icon, size: size, color: style.edge),
            ),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.icon,
              stops: const [0.25, 0.8],
            ).createShader(bounds),
            child: Icon(icon, size: size, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Three people side by side. The group icons of the Material font cut the
/// outer two in half.
class Group3D extends StatelessWidget {
  const Group3D({super.key, required this.style});

  final GameCardStyle style;

  @override
  Widget build(BuildContext context) {
    // The glyph leaves a sixth of its size free on every side.
    Widget person(double left, double top, double size) => Positioned(
      left: left,
      top: top,
      child: Icon3D(icon: Icons.person_rounded, style: style, size: size),
    );

    return SizedBox(
      width: 172,
      height: 74,
      child: Stack(
        clipBehavior: Clip.none,
        children: [person(-12, 4, 72), person(112, 4, 72), person(38, -16, 96)],
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter(this.colors, this.origin);

  static const _rayCount = 12;

  final List<Color> colors;
  final Alignment origin;

  @override
  void paint(Canvas canvas, Size size) {
    final card = Offset.zero & size;
    final center = origin.alongSize(size);
    final reach = size.longestSide * 1.2;

    canvas.drawRect(
      card,
      Paint()
        ..shader = RadialGradient(
          colors: colors,
        ).createShader(Rect.fromCircle(center: center, radius: reach * 0.62)),
    );

    final ray = Paint()..color = Colors.white.withValues(alpha: 0.09);
    const step = 2 * math.pi / _rayCount;
    for (var i = 0; i < _rayCount; i++) {
      canvas.drawPath(
        Path()..addPolygon([
          center,
          center + Offset.fromDirection((i - 0.25) * step, reach),
          center + Offset.fromDirection((i + 0.25) * step, reach),
        ], true),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.origin != origin;
}
