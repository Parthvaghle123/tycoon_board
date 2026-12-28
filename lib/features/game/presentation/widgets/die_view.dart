import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import 'board_camera.dart';

/// A 3D die with [value] on top. When [isRolling] starts it is thrown: it
/// tumbles over the table, bounces, and comes to rest on the new [value].
class DieView extends StatefulWidget {
  const DieView({
    super.key,
    required this.value,
    required this.isRolling,
    required this.size,
  });

  /// How long a throw takes.
  static const rollDuration = Duration(milliseconds: 1050);

  final int value;
  final bool isRolling;
  final double size;

  @override
  State<DieView> createState() => _DieViewState();
}

class _DieViewState extends State<DieView> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(
    vsync: this,
    duration: DieView.rollDuration,
    value: 1,
  );
  final _random = math.Random();

  late _Turn _from = _Turn.toTop(widget.value);
  late _Turn _to = _from;

  /// Axes that the die spins around on its way, and how it drifts.
  List<Point3> _axes = const [(1, 0, 0), (0, 1, 0)];
  double _side = 1;

  @override
  void didUpdateWidget(DieView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _from = _turn;
      _to = _Turn.toTop(widget.value);
      _side = _random.nextBool() ? 1 : -1;
      double some() => _random.nextDouble() - 0.5;
      _axes = [(1, some(), some()), (some(), _side, some())];
      _roll.forward(from: 0);
      GameSounds.play(GameSound.dice);
    } else if (widget.value != oldWidget.value) {
      _to = _Turn.toTop(widget.value);
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  /// Fast at first, slowing down like a real die.
  double get _progress => 1 - math.pow(1 - _roll.value, 2.2).toDouble();

  /// Whole spins on top of the shortest way from the old side to the new one,
  /// so that the die always ends exactly on its value.
  _Turn get _turn {
    final progress = _progress;
    return _Turn.around(_axes[0], progress * 4 * math.pi) *
        _Turn.around(_axes[1], progress * 2 * math.pi) *
        _from.towards(_to, progress);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.isRolling ? 'Die rolling' : 'Die showing ${widget.value}',
    child: AnimatedBuilder(
      animation: _roll,
      builder: (context, _) {
        final time = _roll.value;
        final fading = 1 - time;
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _DiePainter(
            turn: _turn,
            // Three bounces, each lower than the one before.
            lift:
                math.sin(3 * math.pi * math.pow(time, 0.8)).abs() *
                math.pow(fading, 1.3) *
                0.95,
            drift: Offset(
              math.sin(2 * math.pi * time) * fading * 0.55 * _side,
              -math.sin(math.pi * time) * fading * 0.25,
            ),
          ),
        );
      },
    ),
  );
}

/// A rotation in space, as a unit quaternion.
class _Turn {
  const _Turn(this.w, this.x, this.y, this.z);

  factory _Turn.around(Point3 axis, double angle) {
    final (x, y, z) = axis;
    final sin = math.sin(angle / 2) / math.sqrt(x * x + y * y + z * z);
    return _Turn(math.cos(angle / 2), x * sin, y * sin, z * sin);
  }

  /// Brings the side with [value] to the top.
  factory _Turn.toTop(int value) => switch (value) {
    2 => _Turn.around((1, 0, 0), math.pi / 2),
    3 => _Turn.around((0, 1, 0), -math.pi / 2),
    4 => _Turn.around((0, 1, 0), math.pi / 2),
    5 => _Turn.around((1, 0, 0), -math.pi / 2),
    6 => _Turn.around((1, 0, 0), math.pi),
    _ => const _Turn(1, 0, 0, 0),
  };

  final double w;
  final double x;
  final double y;
  final double z;

  _Turn operator *(_Turn b) => _Turn(
    w * b.w - x * b.x - y * b.y - z * b.z,
    w * b.x + x * b.w + y * b.z - z * b.y,
    w * b.y - x * b.z + y * b.w + z * b.x,
    w * b.z + x * b.y - y * b.x + z * b.w,
  );

  /// Part of the shortest way to [other].
  _Turn towards(_Turn other, double part) {
    final dot = w * other.w + x * other.x + y * other.y + z * other.z;
    final a = 1 - part;
    final b = dot < 0 ? -part : part;
    final mixed = _Turn(
      a * w + b * other.w,
      a * x + b * other.x,
      a * y + b * other.y,
      a * z + b * other.z,
    );
    final length = math.sqrt(
      mixed.w * mixed.w +
          mixed.x * mixed.x +
          mixed.y * mixed.y +
          mixed.z * mixed.z,
    );
    return _Turn(
      mixed.w / length,
      mixed.x / length,
      mixed.y / length,
      mixed.z / length,
    );
  }

  Point3 apply(Point3 point) {
    final (px, py, pz) = point;
    final turned = this * _Turn(0, px, py, pz) * _Turn(w, -x, -y, -z);
    return (turned.x, turned.y, turned.z);
  }
}

/// One side of the die: where it faces, and the two directions along it.
typedef _Side = ({int value, Point3 normal, Point3 across, Point3 up});

/// Draws the die, which is 2 wide and centred on the origin, from the front
/// and above. x runs to the right, y towards the viewer and z up.
class _DiePainter extends CustomPainter {
  const _DiePainter({
    required this.turn,
    required this.lift,
    required this.drift,
  });

  final _Turn turn;

  /// Height above the table, and the place on it.
  final double lift;
  final Offset drift;

  static const _tilt = 0.66;
  static const _distance = 10.0;
  static const _rounding = 0.3;

  /// Shows a corner of the die, so that three sides are seen.
  static final _corner = _Turn.around((0, 0, 1), 0.5);

  /// Opposite sides add up to seven.
  static const List<_Side> _sides = [
    (value: 1, normal: (0, 0, 1), across: (1, 0, 0), up: (0, 1, 0)),
    (value: 6, normal: (0, 0, -1), across: (1, 0, 0), up: (0, 1, 0)),
    (value: 2, normal: (0, 1, 0), across: (1, 0, 0), up: (0, 0, 1)),
    (value: 5, normal: (0, -1, 0), across: (1, 0, 0), up: (0, 0, 1)),
    (value: 3, normal: (1, 0, 0), across: (0, 1, 0), up: (0, 0, 1)),
    (value: 4, normal: (-1, 0, 0), across: (0, 1, 0), up: (0, 0, 1)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 2.55;
    final orientation = _corner * turn;
    const inner = 1 - _rounding;
    final corners = [
      for (final x in const [-inner, inner])
        for (final y in const [-inner, inner])
          for (final z in const [-inner, inner]) orientation.apply((x, y, z)),
    ];
    // Keeps the lowest corner on the table while the die tumbles.
    final lowest = corners.map((corner) => corner.$3).reduce(math.min);
    final height = lift - lowest - inner;

    (Offset, double) project(Point3 point) {
      final x = point.$1 + drift.dx;
      final y = point.$2 + drift.dy;
      final z = point.$3 + height;
      final near = y * math.sin(_tilt) + z * math.cos(_tilt);
      final scale = unit / (1 - near / _distance);
      return (
        size.center(Offset.zero) +
            Offset(x, y * math.cos(_tilt) - z * math.sin(_tilt)) * scale,
        scale,
      );
    }

    _paintShadow(canvas, project, height);

    // The rounded body is what eight balls in the corners span.
    final body = Path()
      ..addPolygon(
        _hull([
          for (final corner in corners)
            for (var i = 0; i < 16; i++)
              switch (project(corner)) {
                (final center, final scale) =>
                  center +
                      Offset.fromDirection(i * math.pi / 8, _rounding * scale),
              },
        ]),
        true,
      );
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFC3CCE8), Color(0xFF7A86B4)],
          stops: [0.1, 0.55, 1],
        ).createShader(body.getBounds()),
    );

    for (final side in _sides) {
      final normal = orientation.apply(side.normal);
      final center = (
        normal.$1 + drift.dx,
        normal.$2 + drift.dy,
        normal.$3 + height,
      );
      final facing =
          normal.$1 * -center.$1 +
          normal.$2 * (_distance * math.sin(_tilt) - center.$2) +
          normal.$3 * (_distance * math.cos(_tilt) - center.$3);
      if (facing <= 0) continue;

      final across = orientation.apply(side.across);
      final up = orientation.apply(side.up);
      Offset at(double a, double b) => project((
        normal.$1 + across.$1 * a + up.$1 * b,
        normal.$2 + across.$2 * a + up.$2 * b,
        normal.$3 + across.$3 * a + up.$3 * b,
      )).$1;
      _paintSide(canvas, side.value, normal, at);
    }
  }

  void _paintShadow(
    Canvas canvas,
    (Offset, double) Function(Point3) project,
    double height,
  ) {
    final (center, scale) = project((0.12, 0.15, -1 - height));
    // Wider and fainter while the die is in the air.
    final spread = 1 + lift * 0.12;
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: 2.7 * scale * spread,
        height: 2.2 * scale * spread,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, 0.5 / (1 + lift))
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          scale * (0.12 + lift * 0.08),
        ),
    );
  }

  void _paintSide(
    Canvas canvas,
    int value,
    Point3 normal,
    Offset Function(double, double) at,
  ) {
    // The light comes from the upper left, in front of the table.
    final light = math.max(
      -0.42 * normal.$1 + 0.3 * normal.$2 + 0.86 * normal.$3,
      0,
    );
    Color lit(Color dark, Color bright) =>
        Color.lerp(dark, bright, 0.25 + 0.75 * light)!;

    void square(double half, double radius, Color color) {
      final flat = half - radius;
      canvas.drawPath(
        Path()..addPolygon([
          for (var corner = 0; corner < 4; corner++)
            for (var step = 0; step <= 5; step++)
              switch ((corner + step / 5) * math.pi / 2) {
                final angle => at(
                  (corner == 0 || corner == 3 ? flat : -flat) +
                      radius * math.cos(angle),
                  (corner < 2 ? flat : -flat) + radius * math.sin(angle),
                ),
              },
        ], true),
        Paint()..color = color,
      );
    }

    // Two steps make the edges look round.
    square(0.88, 0.32, lit(const Color(0xFF9AA5CC), const Color(0xFFE9EDF8)));
    square(0.79, 0.3, lit(const Color(0xFFA9B3D6), Colors.white));

    void dot(Offset place, double radius, Color color) => canvas.drawPath(
      Path()..addPolygon([
        for (var i = 0; i < 20; i++)
          at(
            place.dx + radius * math.cos(i * math.pi / 10),
            place.dy + radius * math.sin(i * math.pi / 10),
          ),
      ], true),
      Paint()..color = color,
    );

    const d = 0.44;
    final radius = value == 1 ? 0.27 : 0.17;
    final (dark, bright) = value == 1
        ? (const Color(0xFF8E0F1A), const Color(0xFFE5323E))
        : (const Color(0xFF0D1230), const Color(0xFF2B3368));
    for (final place in [
      if (value.isOdd) Offset.zero,
      if (value > 1) ...const [Offset(-d, -d), Offset(d, d)],
      if (value > 3) ...const [Offset(d, -d), Offset(-d, d)],
      if (value == 6) ...const [Offset(-d, 0), Offset(d, 0)],
    ]) {
      // A hollow: a bright rim, and a floor that is darker than its edge.
      dot(
        place,
        radius * 1.16,
        lit(const Color(0xFF8792BD), const Color(0xFFCDD5EC)),
      );
      dot(place, radius, lit(dark, bright));
      dot(place, radius * 0.68, dark);
    }
  }

  /// The smallest convex outline around [points].
  static List<Offset> _hull(List<Offset> points) {
    final sorted = [...points]
      ..sort(
        (a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy),
      );
    List<Offset> half(Iterable<Offset> points) {
      final chain = <Offset>[];
      for (final point in points) {
        while (chain.length > 1) {
          final a = chain[chain.length - 1] - chain[chain.length - 2];
          final b = point - chain[chain.length - 1];
          if (a.dx * b.dy - a.dy * b.dx > 0) break;
          chain.removeLast();
        }
        chain.add(point);
      }
      return chain..removeLast();
    }

    return [...half(sorted), ...half(sorted.reversed)];
  }

  // Only rebuilt while the die moves, or for a new value.
  @override
  bool shouldRepaint(_DiePainter oldDelegate) => true;
}
