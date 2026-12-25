import 'package:material_ui/material_ui.dart';

/// Isometric domed bank that stands in the middle of the board.
class BankPainter extends CustomPainter {
  const BankPainter();

  static const _cream = Color(0xFFF4EAD0);
  static const _creamShade = Color(0xFFDCCBA4);
  static const _creamDark = Color(0xFFC2AE84);
  static const _stone = Color(0xFFCDB98F);
  static const _slate = Color(0xFF3C4058);
  static const _slateDark = Color(0xFF272A3E);
  static const _teal = Color(0xFF2E9C9A);

  @override
  void paint(Canvas canvas, Size size) {
    // The scene below is about 17.6 units wide and 16.5 units tall.
    final unit = (size.width / 18.4).clamp(0.0, size.height / 17.2);
    canvas
      ..translate(size.width / 2, size.height / 2 + unit * 2.1)
      ..scale(unit);

    _box(
      canvas,
      0,
      10,
      0,
      10,
      -1,
      0,
      _slate,
      const Color(0xFF30344A),
      _slateDark,
    );
    for (final (x, y) in const [(8.0, 8.0), (0.5, 8.0), (8.0, 0.5)]) {
      _box(
        canvas,
        x,
        x + 1.5,
        y,
        y + 1.5,
        0,
        0.12,
        const Color(0xFF93C94B),
        const Color(0xFF6B9E2F),
        const Color(0xFF5B8A26),
      );
    }

    // Main block with its cornice and roof.
    _box(canvas, 1.2, 7, 1.2, 7, 0, 5, _cream, _creamShade, _cream);
    for (final swap in const [false, true]) {
      for (final z in const [0.9, 3.4]) {
        for (final at in const [1.75, 5.85]) {
          _window(canvas, at, z, swap);
        }
      }
      _window(canvas, 3.8, 3.4, swap);
    }
    _box(
      canvas,
      0.8,
      7.4,
      0.8,
      7.4,
      5,
      5.6,
      const Color(0xFFFFF8E6),
      _creamDark,
      _stone,
    );
    _dome(canvas);

    _portico(canvas, swap: false);
    _portico(canvas, swap: true);
  }

  /// Projects a point of the scene; x runs down-right and y down-left.
  Offset _project(double x, double y, double z) =>
      Offset((x - y) * 0.866, (x + y) * 0.5 - 5 - z);

  /// Like [_project], mirrored for the left-facing side when [swap] is set.
  Offset _side(double depth, double along, double z, bool swap) =>
      swap ? _project(along, depth, z) : _project(depth, along, z);

  void _polygon(Canvas canvas, List<Offset> points, Color color) => canvas
    ..drawPath(Path()..addPolygon(points, true), Paint()..color = color)
    // Hides the hairline gaps between neighbouring faces.
    ..drawPath(
      Path()..addPolygon(points, true),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.03,
    );

  void _box(
    Canvas canvas,
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Color top,
    Color right,
    Color left,
  ) {
    _polygon(canvas, [
      _project(x1, y0, z0),
      _project(x1, y1, z0),
      _project(x1, y1, z1),
      _project(x1, y0, z1),
    ], right);
    _polygon(canvas, [
      _project(x0, y1, z0),
      _project(x1, y1, z0),
      _project(x1, y1, z1),
      _project(x0, y1, z1),
    ], left);
    _polygon(canvas, [
      _project(x0, y0, z1),
      _project(x1, y0, z1),
      _project(x1, y1, z1),
      _project(x0, y1, z1),
    ], top);
  }

  void _window(Canvas canvas, double at, double z, bool swap) {
    List<Offset> pane(double grow) => [
      _side(7, at - grow, z - grow, swap),
      _side(7, at + 0.6 + grow, z - grow, swap),
      _side(7, at + 0.6 + grow, z + 1.1 + grow, swap),
      _side(7, at - grow, z + 1.1 + grow, swap),
    ];
    _polygon(canvas, pane(0.12), Colors.white);
    _polygon(canvas, pane(0), _teal);
  }

  void _dome(Canvas canvas) {
    final base = _project(4.1, 4.1, 5.6);
    const radius = 2.75;
    Rect ring(double z) => Rect.fromCenter(
      center: base - Offset(0, z),
      width: radius * 2,
      height: radius * 1.12,
    );

    void drum(double from, double to, Color color) => canvas
      ..drawOval(ring(from), Paint()..color = color)
      ..drawRect(
        Rect.fromLTRB(
          base.dx - radius,
          base.dy - to,
          base.dx + radius,
          base.dy - from,
        ),
        Paint()..color = color,
      );

    drum(0, 0.7, _slate);
    drum(0.7, 1, _cream);

    final center = base - const Offset(0, 1);
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..drawPath(
        Path()
          ..addArc(bounds, 3.14159265, 3.14159265)
          ..addOval(ring(1)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.55),
            radius: 0.95,
            colors: [Color(0xFFEBDCB4), Color(0xFFCDB887), Color(0xFFA48D5C)],
            stops: [0, 0.5, 1],
          ).createShader(bounds),
      )
      ..drawOval(
        Rect.fromCenter(
          center: center + const Offset(-1.15, -1.55),
          width: 0.8,
          height: 0.55,
        ),
        Paint()..color = const Color(0xCCFFFFFF),
      )
      ..drawOval(
        Rect.fromCenter(
          center: center - const Offset(0, radius - 0.12),
          width: 1.1,
          height: 0.45,
        ),
        Paint()..color = _cream,
      );
  }

  /// Entrance with a floor, four columns and a gabled roof.
  void _portico(Canvas canvas, {required bool swap}) {
    const from = 2.5;
    const to = 5.7;
    const front = 9.0;
    const middle = (from + to) / 2;
    const eaves = 3.4;
    Offset p(double depth, double along, double z) =>
        _side(depth, along, z, swap);

    void slab(double z0, double z1, double grow, Color top) => swap
        ? _box(
            canvas,
            from - grow,
            to + grow,
            7,
            front + grow,
            z0,
            z1,
            top,
            _creamDark,
            _creamShade,
          )
        : _box(
            canvas,
            7,
            front + grow,
            from - grow,
            to + grow,
            z0,
            z1,
            top,
            _creamDark,
            _creamShade,
          );

    slab(0, 0.35, 0.25, _cream);

    // Doorway in the shade behind the columns.
    _polygon(canvas, [
      p(7, 3.5, 0.35),
      p(7, 4.7, 0.35),
      p(7, 4.7, 2.7),
      p(7, 3.5, 2.7),
    ], const Color(0xFF7A6644));

    for (final along in const [2.75, 3.65, 4.55, 5.45]) {
      final foot = p(front - 0.25, along, 0.35);
      final column = Rect.fromLTRB(
        foot.dx - 0.21,
        foot.dy - 2.75,
        foot.dx + 0.21,
        foot.dy,
      );
      canvas
        ..drawRect(
          column,
          Paint()
            ..shader = const LinearGradient(
              colors: [Colors.white, _cream, _creamDark],
            ).createShader(column),
        )
        ..drawRect(
          Rect.fromLTRB(
            column.left - 0.1,
            column.bottom - 0.2,
            column.right + 0.1,
            column.bottom + 0.08,
          ),
          Paint()..color = _cream,
        );
    }

    slab(3, eaves, 0.2, _cream);

    // Roof: far slope, near slope, then the slate pediment in front.
    for (final (edge, color) in const [
      (from - 0.3, Color(0xFFFFFBEF)),
      (to + 0.3, Color(0xFFF1E6CB)),
    ]) {
      _polygon(canvas, [
        p(7, edge, eaves),
        p(front + 0.35, edge, eaves),
        p(front + 0.35, middle, eaves + 1.45),
        p(7, middle, eaves + 1.45),
      ], color);
    }
    List<Offset> gable(double inset) => [
      p(front + 0.35, from - 0.3 + inset * 2.2, eaves + inset),
      p(front + 0.35, to + 0.3 - inset * 2.2, eaves + inset),
      p(front + 0.35, middle, eaves + 1.45 - inset * 1.1),
    ];
    _polygon(canvas, gable(0), _cream);
    _polygon(canvas, gable(0.17), _slate);
    canvas.drawCircle(
      p(front + 0.35, middle, eaves + 0.55),
      0.2,
      Paint()..color = _cream,
    );
  }

  @override
  bool shouldRepaint(BankPainter oldDelegate) => false;
}
