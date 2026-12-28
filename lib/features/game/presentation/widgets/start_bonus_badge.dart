import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/game_state.dart';
import 'bonus_coin.dart';

/// Pops up over the board when a player gets the START bonus: a big coin in a
/// burst of light, on a panel with the amount and who gets it.
class StartBonusBadge extends StatelessWidget {
  const StartBonusBadge({
    super.key,
    required this.playerName,
    required this.playerIndex,
  });

  /// Middle of the big coin, from the middle of the top edge.
  static const coinCenter = Offset(0, 46);

  static const _width = 220.0;
  static const _coinWidth = 72.0;
  static const _panelTop = 50.0;

  final String playerName;
  final int playerIndex;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: SizedBox(
        width: _width,
        child: CustomPaint(
          painter: const _GlowPainter(),
          foregroundPainter: const _CoinPainter(),
          child: Padding(
            padding: const EdgeInsets.only(top: _panelTop, bottom: 6),
            child: _buildPanel(context),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 32, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A4FA8), AppColors.surface],
        ),
        border: Border.all(color: AppColors.buttonRim, width: 3),
        boxShadow: const [
          BoxShadow(color: AppColors.buttonEdge, offset: Offset(0, 6)),
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 18,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'START BONUS',
            style: textTheme.titleSmall?.copyWith(
              color: Colors.white,
              height: 1.2,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            '+${formatMoney(GamePlayer.startBonus)}',
            style: textTheme.headlineLarge?.copyWith(
              fontSize: 42,
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: AppColors.gold,
              shadows: const [
                Shadow(color: Color(0xB3000000), offset: Offset(0, 3)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _buildPlayer(textTheme),
        ],
      ),
    );
  }

  /// Who gets the money, in their colour.
  Widget _buildPlayer(TextTheme textTheme) {
    final (light, dark) = playerColors[playerIndex];
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 12, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(light, dark, 0.6)!, dark],
        ),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerPawn(playerIndex: playerIndex, height: 22),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              playerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                color: Colors.white,
                height: 1.2,
                shadows: const [
                  Shadow(color: Color(0x99000000), offset: Offset(0, 1.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A glow and rays of light behind the coin.
class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  static const _radius = 92.0;
  static const _rayCount = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.topCenter(Offset.zero) + StartBonusBadge.coinCenter;
    final bounds = Rect.fromCircle(center: center, radius: _radius);
    Paint light(double alpha) => Paint()
      ..shader = RadialGradient(
        colors: [Color.fromRGBO(255, 226, 120, alpha), const Color(0x00FFE278)],
        stops: const [0.3, 1],
      ).createShader(bounds);

    final rays = Path();
    const step = 2 * math.pi / _rayCount;
    for (var i = 0; i < _rayCount; i++) {
      rays.addPolygon([
        center,
        center + Offset.fromDirection((i - 0.24) * step, _radius),
        center + Offset.fromDirection((i + 0.24) * step, _radius),
      ], true);
    }
    canvas
      ..drawCircle(center, _radius, light(0.75))
      ..drawPath(rays, light(0.9));
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => false;
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.topCenter(Offset.zero) + StartBonusBadge.coinCenter;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(StartBonusBadge._coinWidth / BonusCoin.width);
    BonusCoin.paint(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => false;
}
