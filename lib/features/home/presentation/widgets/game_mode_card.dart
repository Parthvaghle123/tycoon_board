import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The colours of one [GameModeCard].
class GameModeStyle {
  const GameModeStyle({
    required this.rim,
    required this.face,
    required this.edge,
    required this.icon,
  });

  final Color rim;

  /// Gradient of the card, from the lit centre outwards.
  final List<Color> face;

  /// Dark shade of the card's 3D side and the icon's side.
  final Color edge;

  /// Gradient of the icon, top to bottom.
  final List<Color> icon;
}

/// Game menu tile with a large 3D icon over light rays and a title strip.
/// Sinks into its edge while pressed.
class GameModeCard extends StatefulWidget {
  const GameModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.style,
    required this.height,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final GameModeStyle style;

  /// Total height, including the 3D edge.
  final double height;
  final VoidCallback onTap;

  @override
  State<GameModeCard> createState() => _GameModeCardState();
}

class _GameModeCardState extends State<GameModeCard> {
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
              painter: _RaysPainter(style.face),
              child: Material(
                type: MaterialType.transparency,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: widget.onTap,
                    onHighlightChanged: (value) =>
                        setState(() => _pressed = value),
                    child: _buildContent(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: FittedBox(
              child: _Icon3D(icon: widget.icon, style: widget.style),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 5),
          color: widget.style.edge.withValues(alpha: 0.6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  widget.title,
                  style: textTheme.titleLarge?.copyWith(
                    height: 1.1,
                    shadows: [
                      Shadow(
                        color: widget.style.edge,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
                Text(
                  widget.subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A glyph with a gradient front and stacked copies below it as its side.
class _Icon3D extends StatelessWidget {
  const _Icon3D({required this.icon, required this.style});

  static const _size = 96.0;
  static const _depth = 6;

  final IconData icon;
  final GameModeStyle style;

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
              child: Icon(icon, size: _size, color: style.edge),
            ),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.icon,
              stops: const [0.25, 0.8],
            ).createShader(bounds),
            child: Icon(icon, size: _size, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter(this.colors);

  static const _rayCount = 12;

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final card = Offset.zero & size;
    // The rays start behind the icon, which sits above the title strip.
    final center = Offset(size.width / 2, size.height * 0.36);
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
          center + Offset.fromDirection(i * step, reach),
          center + Offset.fromDirection((i + 0.5) * step, reach),
        ], true),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => oldDelegate.colors != colors;
}
