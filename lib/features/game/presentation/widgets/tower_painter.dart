import 'package:material_ui/material_ui.dart';

/// Isometric tower that gets taller, and gains neighbours, with each [level].
class TowerPainter extends CustomPainter {
  const TowerPainter({required this.level});

  final int level;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn upwards from the origin. The view widens as the tower grows, so
    // that a low building does not look lost.
    final viewHeight = 56.0 + level * 13;
    canvas
      ..translate(size.width / 2, size.height)
      ..scale(size.height / viewHeight);

    if (level >= 2) _block(canvas, const Offset(-36, -6), 15, 3);
    if (level >= 1) _block(canvas, const Offset(36, -6), 15, 2);
    _block(canvas, Offset.zero, 22, 2 + level);
  }

  /// A block standing on [foot], its front corner, with [floors] floors.
  void _block(Canvas canvas, Offset foot, double half, int floors) {
    const floorHeight = 13.5;
    final rise = half * 0.42;
    final height = floors * floorHeight + 3;
    Offset at(double side, double along, double z) =>
        foot + Offset(side * half * along, -rise * along - z);

    void face(double side, List<Color> colors, Color glass) {
      canvas.drawPath(
        Path()..addPolygon([
          at(side, 0, 0),
          at(side, 1, 0),
          at(side, 1, height),
          at(side, 0, height),
        ], true),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(Rect.fromPoints(at(side, 0, 0), at(side, 1, height))),
      );
      for (var floor = 0; floor < floors; floor++) {
        final z = floor * floorHeight + 4;
        for (final along in const [0.14, 0.58]) {
          canvas.drawPath(
            Path()..addPolygon([
              at(side, along, z),
              at(side, along + 0.28, z),
              at(side, along + 0.28, z + 8),
              at(side, along, z + 8),
            ], true),
            Paint()..color = glass,
          );
        }
      }
    }

    face(-1, const [
      Color(0xFFFFFBEF),
      Color(0xFFEBDDB9),
    ], const Color(0xFF37A7D8));
    face(1, const [
      Color(0xFFE0CFA4),
      Color(0xFFBBA574),
    ], const Color(0xFF1F6F9E));

    // Red roof with a lighter middle.
    void roof(double inset, double z, Color color) => canvas.drawPath(
      Path()..addPolygon([
        foot + Offset(0, -z - inset * rise),
        foot + Offset(half * (1 - inset), -rise - z),
        foot + Offset(0, -rise * (2 - inset) - z),
        foot + Offset(-half * (1 - inset), -rise - z),
      ], true),
      Paint()..color = color,
    );
    roof(-0.12, height, const Color(0xFFB5312B));
    roof(-0.12, height + 2.5, const Color(0xFFF0604C));
    roof(0.25, height + 2.5, const Color(0xFFFF8C73));
  }

  @override
  bool shouldRepaint(TowerPainter oldDelegate) => oldDelegate.level != level;
}
