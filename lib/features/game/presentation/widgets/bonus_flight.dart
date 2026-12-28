import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/game_state.dart';

/// Where the coins of the START bonus start, and the cards they can fly to.
typedef BonusFlightKeys = ({GlobalKey board, List<GlobalKey> players});

/// Lets coins fly from the board to the card of the player who gets the START
/// bonus. The money counts up on the card as they arrive.
class BonusFlight extends StatefulWidget {
  const BonusFlight({super.key, required this.game, required this.builder});

  final GameState game;

  /// Builds the page below the coins. It puts the keys on the board and on the
  /// players' cards, and each card in a [BonusReceiver].
  final Widget Function(BonusFlightKeys keys, Animation<double> flight) builder;

  @override
  State<BonusFlight> createState() => _BonusFlightState();
}

class _BonusFlightState extends State<BonusFlight>
    with SingleTickerProviderStateMixin {
  /// Fits in the pause that the game makes on START.
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
    value: 1,
  );
  final _overlay = GlobalKey();
  late final BonusFlightKeys _keys = (
    board: GlobalKey(),
    players: [for (final _ in widget.game.players) GlobalKey()],
  );

  /// The way of the coins, once it is known.
  (Offset, Offset)? _way;

  @override
  void didUpdateWidget(BonusFlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isPaid = widget.game.event is StartBonusPaid;
    if (!isPaid || oldWidget.game.event is StartBonusPaid) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _way = null;
    _flight.forward(from: 0);
    final receiver = widget.game.currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final from = _centerOf(_keys.board);
      final to = _centerOf(_keys.players[receiver]);
      if (from != null && to != null) _way = (from, to);
    });
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  Offset? _centerOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final overlay = _overlay.currentContext?.findRenderObject();
    if (box == null || overlay == null) return null;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: overlay);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      widget.builder(_keys, _flight),
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              key: _overlay,
              painter: _CoinsPainter(_flight, () => _way),
            ),
          ),
        ),
      ),
    ],
  );
}

/// When each coin leaves and arrives, as parts of the flight.
abstract final class _Coins {
  static const count = 10;
  static const _travel = 0.42;
  static const _interval = 0.045;

  static double _start(int coin) => 0.16 + coin * _interval;

  /// How far a coin is on its way, from 0 to 1.
  static double progress(int coin, double flight) =>
      ((flight - _start(coin)) / _travel).clamp(0.0, 1.0);

  /// From 0, when the last of the [arrived] coins came, to 1 at the next one.
  static double sinceArrival(int arrived, double flight) => arrived == 0
      ? 0
      : ((flight - _start(arrived - 1) - _travel) / _interval).clamp(0.0, 1.0);

  static int arrived(double flight) => [
    for (var coin = 0; coin < count; coin++)
      if (progress(coin, flight) == 1) coin,
  ].length;
}

/// The card of a player. While coins fly to it, it holds back the money that
/// is still in the air, and it bounces with every coin that arrives.
class BonusReceiver extends StatelessWidget {
  const BonusReceiver({
    super.key,
    required this.flight,
    required this.isReceiving,
    required this.player,
    required this.builder,
  });

  final Animation<double> flight;
  final bool isReceiving;
  final GamePlayer player;
  final Widget Function(GamePlayer player) builder;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: flight,
    builder: (context, _) {
      final arrived = isReceiving ? _Coins.arrived(flight.value) : null;
      if (arrived == null || arrived == _Coins.count) {
        return Transform.scale(scale: 1, child: builder(player));
      }
      final missing =
          GamePlayer.startBonus * (_Coins.count - arrived) ~/ _Coins.count;
      final beat = _Coins.sinceArrival(arrived, flight.value);
      return Transform.scale(
        scale: 1 + 0.05 * math.sin(beat * math.pi),
        child: builder(player.copyWith(cash: player.cash - missing)),
      );
    },
  );
}

class _CoinsPainter extends CustomPainter {
  _CoinsPainter(this.flight, this.way) : super(repaint: flight);

  final Animation<double> flight;
  final (Offset, Offset)? Function() way;

  static final _dollar = TextPainter(
    text: const TextSpan(
      text: r'$',
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontSize: 20,
        height: 1,
        fontWeight: FontWeight.w800,
        color: Color(0xFF9A5206),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (flight.isCompleted) return;
    final way = this.way();
    if (way == null) return;
    final (from, to) = way;
    // The first coins, which are ahead, lie on top.
    for (var coin = _Coins.count - 1; coin >= 0; coin--) {
      final progress = _Coins.progress(coin, flight.value);
      if (progress == 0 || progress == 1) continue;
      _paintCoin(canvas, coin, progress, from, to);
    }
  }

  void _paintCoin(
    Canvas canvas,
    int coin,
    double progress,
    Offset from,
    Offset to,
  ) {
    // Bursts out of the badge to all sides, then curves to the card.
    final burst = Offset.fromDirection(
      coin * 2.4,
      math.max((to - from).distance * 0.45, 70),
    );
    final t = Curves.easeInOut.transform(progress);
    final u = 1 - t;
    final at =
        from * (u * u * u) +
        (from + burst) * (3 * u * u * t) +
        Offset.lerp(from + burst, to, 0.7)! * (3 * u * t * t) +
        to * (t * t * t);
    final scale =
        math.min(progress * 6, 1.0) * (progress > 0.8 ? 1.9 - progress : 1.1);

    canvas
      ..save()
      ..translate(at.dx, at.dy)
      // Turns around its upright axis, but is never seen from the side.
      ..scale(
        scale * (0.65 + 0.35 * math.cos(progress * 4 * math.pi + coin)),
        scale,
      )
      ..drawCircle(
        const Offset(0, 3),
        14,
        Paint()
          ..color = const Color(0x59000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawCircle(Offset.zero, 14, Paint()..color = const Color(0xFFB8690C))
      ..drawCircle(Offset.zero, 12, Paint()..shader = _gold);
    _dollar.paint(canvas, Offset(-_dollar.width / 2, -_dollar.height / 2));
    canvas.restore();
  }

  static final _gold = const RadialGradient(
    center: Alignment(-0.3, -0.4),
    colors: [Color(0xFFFFF3B0), Color(0xFFFFC93C), Color(0xFFF0A01A)],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 12));

  @override
  bool shouldRepaint(_CoinsPainter oldDelegate) => false;
}
