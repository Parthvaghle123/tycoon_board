import 'package:material_ui/material_ui.dart';

/// The name of the game in thick golden 3D letters.
class GameTitle extends StatelessWidget {
  const GameTitle({super.key});

  static const _depth = 7;
  static const _outline = Color(0xFF2A1266);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'Tycoon Board',
    excludeSemantics: true,
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Word(
          'TYCOON',
          size: 74,
          face: [Color(0xFFFFF6BF), Color(0xFFFFC42E), Color(0xFFF08A12)],
          side: Color(0xFFA5561E),
        ),
        _Word(
          'BOARD',
          size: 56,
          face: [Colors.white, Color(0xFFDCE8FF), Color(0xFF9DBEFF)],
          side: Color(0xFF3B5BB5),
        ),
      ],
    ),
  );
}

class _Word extends StatelessWidget {
  const _Word(
    this.text, {
    required this.size,
    required this.face,
    required this.side,
  });

  final String text;
  final double size;

  /// Gradient of the front, top to bottom.
  final List<Color> face;
  final Color side;

  @override
  Widget build(BuildContext context) {
    Widget layer({Color? color, Paint? paint}) => Text(
      text,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: size,
        height: 0.98,
        letterSpacing: 2,
        fontWeight: FontWeight.w800,
        fontVariations: const [FontVariation.weight(800)],
        color: color,
        foreground: paint,
      ),
    );
    Paint outline() => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeJoin = StrokeJoin.round
      ..color = GameTitle._outline;

    return Padding(
      // Room for the outline and the side.
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final y in [GameTitle._depth + 3.0, 0.0])
            Transform.translate(
              offset: Offset(0, y),
              child: layer(paint: outline()),
            ),
          for (var y = GameTitle._depth; y > 0; y--)
            Transform.translate(
              offset: Offset(0, y.toDouble()),
              child: layer(color: side),
            ),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: face,
              stops: const [0.2, 0.52, 0.85],
            ).createShader(bounds),
            child: layer(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
