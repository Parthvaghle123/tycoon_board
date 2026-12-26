import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'board_camera.dart';

/// A round, glossy pawn standing on the board. It is drawn as thin discs, one
/// on top of the other. The camera always looks down, so a higher disc always
/// covers the ones below it.
class PawnModel {
  const PawnModel(this._canvas, this._camera);

  final Canvas _canvas;
  final BoardCamera _camera;

  // All sizes are for a pawn that is 1 tall.
  static const _headRadius = 0.17;
  static const _headCenter = 0.82;
  static const _baseRadius = 0.215;

  /// Radius and height along the side of the pawn, from the foot to the neck.
  static final List<Offset> _outline = [
    const Offset(0.195, 0),
    const Offset(0.21, 0.015),
    for (var z = 0.03; z < 0.085; z += 0.018) Offset(_baseRadius, z),
    const Offset(0.208, 0.1),
    const Offset(0.19, 0.115),
    const Offset(0.16, 0.125),
    for (var i = 0; i <= 22; i++)
      Offset(0.072 + 0.08 * math.pow(1 - i / 22, 2.4), 0.13 + 0.46 * i / 22),
    const Offset(0.105, 0.595),
    const Offset(0.125, 0.607),
    const Offset(0.13, 0.622),
    const Offset(0.125, 0.637),
    const Offset(0.105, 0.65),
  ];

  /// Where the shades of a disc are worked out, from its left to its right.
  static const _across = [0.0, 0.12, 0.28, 0.45, 0.62, 0.8, 1.0];

  /// Paints a pawn [height] tall, [lift] above the [ground] it hops over.
  void paint({
    required Offset at,
    required double ground,
    required double lift,
    required double height,
    required (Color light, Color dark) colors,
  }) {
    _paintShadow(at, ground, lift, height);

    final flatness = math.cos(_camera.tilt);
    for (var i = 0; i < _outline.length; i++) {
      final side =
          _outline[math.min(i + 1, _outline.length - 1)] -
          _outline[math.max(i - 1, 0)];
      final point = (at.dx, at.dy, ground + lift + _outline[i].dy * height);
      final radius = _outline[i].dx * height * _camera.scaleAt(point);
      final disc = Rect.fromCenter(
        center: _camera.project(point),
        width: radius * 2,
        height: radius * 2 * flatness,
      );
      _canvas.drawOval(
        disc,
        Paint()
          ..shader = LinearGradient(
            colors: [
              for (final x in _across)
                _shade(
                  x * 2 - 1,
                  outwards: side.dy / side.distance,
                  upwards: -side.dx / side.distance,
                  colors: colors,
                ),
            ],
            stops: _across,
          ).createShader(disc),
      );
    }
    _paintHead(
      (at.dx, at.dy, ground + lift + _headCenter * height),
      height,
      colors,
    );
  }

  /// Colour of the front of a disc, [right] of its middle (-1 to 1). Like the
  /// board, it is lit from the viewer's upper left.
  static Color _shade(
    double right, {
    required double outwards,
    required double upwards,
    required (Color, Color) colors,
  }) {
    final towards = math.sqrt(math.max(0, 1 - right * right));
    final light = outwards * (-0.55 * right + 0.45 * towards) + 0.7 * upwards;
    final (bright, dark) = colors;
    final deep = Color.lerp(dark, Colors.black, 0.45)!;
    if (light < 0.3) return Color.lerp(deep, dark, math.max(light, 0) / 0.3)!;
    final color = Color.lerp(dark, bright, (light - 0.3) / 0.45)!;
    // A narrow glossy streak.
    final gloss = math.max(0.0, 1 - (right + 0.5).abs() / 0.3) * outwards;
    return Color.lerp(color, Colors.white, gloss * 0.45)!;
  }

  void _paintHead(Point3 center, double height, (Color, Color) colors) {
    final (bright, dark) = colors;
    final ball = Rect.fromCircle(
      center: _camera.project(center),
      radius: _headRadius * height * _camera.scaleAt(center),
    );
    final r = ball.width / 2;
    final shine = Rect.fromCenter(
      center: ball.center + Offset(-r * 0.36, -r * 0.46),
      width: r * 0.62,
      height: r * 0.44,
    );
    _canvas
      ..drawOval(
        ball,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.36, -0.46),
            radius: 0.95,
            colors: [
              Color.lerp(bright, Colors.white, 0.35)!,
              bright,
              dark,
              Color.lerp(dark, Colors.black, 0.45)!,
            ],
            stops: const [0, 0.25, 0.68, 1],
          ).createShader(ball),
      )
      ..drawOval(
        shine,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xF2FFFFFF), Color(0x00FFFFFF)],
            stops: [0.25, 1],
          ).createShader(shine),
      );
  }

  /// Falls away from the light. It grows fainter while the pawn is in the air.
  void _paintShadow(Offset at, double ground, double lift, double height) {
    final center = _camera.project((at.dx, at.dy, ground));
    final size = height * _camera.scaleAt((at.dx, at.dy, ground));
    final air = lift / height;
    final flatness = math.cos(_camera.tilt);
    final blur = size * (0.035 + air * 0.06);
    Paint paint(double opacity) => Paint()
      ..color = Colors.black.withValues(alpha: opacity / (1 + air * 1.5))
      ..maskFilter = ui.MaskFilter.blur(BlurStyle.normal, blur);

    _canvas
      // The long shadow of the body.
      ..save()
      ..translate(center.dx + size * air * 0.3, center.dy + size * air * 0.1)
      ..scale(1, flatness)
      ..rotate(0.35)
      ..drawRRect(
        RRect.fromLTRBR(
          0,
          -size * 0.15,
          size * 0.5,
          size * 0.15,
          Radius.circular(size * 0.15),
        ),
        paint(0.3),
      )
      ..drawCircle(Offset.zero, size * (_baseRadius + 0.03), paint(0.5))
      ..restore();
  }
}
