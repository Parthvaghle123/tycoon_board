import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_card.dart';
import '../../domain/city_group.dart';
import 'city_colors.dart';
import 'popup_hero.dart';
import 'tower_painter.dart';

/// Skyline in the group's colour behind the property that a popup is about.
class CityHero extends StatelessWidget {
  /// The auctioneer's hammer, for a tile that is for sale. A utility's own
  /// [icon] stands beside it.
  const CityHero.sale({
    super.key,
    required this.group,
    required this.amount,
    this.icon,
  }) : level = null,
       isForSale = true;

  /// A tower that grows with every upgrade, below its stars.
  const CityHero.tower({
    super.key,
    required this.group,
    required this.amount,
    required int this.level,
  }) : icon = null,
       isForSale = false;

  /// The [icon] of a utility, which has no upgrades.
  const CityHero.utility({
    super.key,
    required this.group,
    required this.amount,
    required IconData this.icon,
  }) : level = null,
       isForSale = false;

  final CityGroup group;
  final int amount;
  final int? level;
  final IconData? icon;
  final bool isForSale;

  @override
  Widget build(BuildContext context) {
    final (light, dark) = cityGroupColors[group]!;
    return PopupHero(
      background: _ScenePainter(light, dark),
      tag: formatMoney(amount),
      child: _buildSubject(),
    );
  }

  Widget _buildSubject() {
    final level = this.level;
    if (level == null) {
      return FittedBox(
        child: Row(
          children: [
            if (icon case final icon?)
              Icon3D(icon: icon, style: GameCardStyle.blue),
            if (icon != null && isForSale) const SizedBox(width: 24),
            if (isForSale)
              const Icon3D(
                icon: Icons.gavel_rounded,
                style: GameCardStyle.gold,
              ),
          ],
        ),
      );
    }
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < CityGroup.maxLevel; i++)
              Icon(
                Icons.star_rounded,
                size: 26,
                color: i < level ? AppColors.gold : const Color(0x73101433),
                shadows: i < level
                    ? const [
                        Shadow(color: Color(0xFF8A4B08), offset: Offset(0, 2)),
                      ]
                    : null,
              ),
          ],
        ),
        Expanded(
          child: CustomPaint(
            size: const Size(150, double.infinity),
            painter: TowerPainter(level: level),
          ),
        ),
      ],
    );
  }
}

/// Light rays, a skyline and a street, all shades of the group's colour.
class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.light, this.dark);

  // Width and height of each building, as fractions of the scene.
  static const _buildings = [
    (0.10, 0.34),
    (0.08, 0.52),
    (0.10, 0.28),
    (0.09, 0.44),
    (0.13, 0.24),
    (0.13, 0.30),
    (0.09, 0.48),
    (0.10, 0.32),
    (0.08, 0.56),
    (0.10, 0.38),
  ];

  final Color light;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = Offset.zero & size;
    final center = Offset(size.width / 2, size.height * 0.45);
    final glow = Color.lerp(light, Colors.white, 0.65)!;
    canvas.drawRect(
      scene,
      Paint()
        ..shader = RadialGradient(
          radius: 1.3,
          colors: [glow, light, dark],
          stops: const [0, 0.35, 1],
        ).createShader(scene),
    );

    final ray = Paint()..color = const Color(0x26FFFFFF);
    const step = math.pi / 7;
    for (var i = 0; i < 14; i++) {
      canvas.drawPath(
        Path()..addPolygon([
          center,
          center + Offset.fromDirection((i - 0.25) * step, size.width),
          center + Offset.fromDirection((i + 0.25) * step, size.width),
        ], true),
        ray,
      );
    }

    final street = size.height * 0.8;
    final wall = Paint()
      ..color = Color.lerp(dark, Colors.black, 0.3)!.withValues(alpha: 0.6);
    final window = Paint()..color = const Color(0xB3FFE59A);
    var left = 0.0;
    for (final (index, (widthFactor, heightFactor)) in _buildings.indexed) {
      final building = Rect.fromLTRB(
        left + 1,
        street - size.height * heightFactor,
        left + size.width * widthFactor - 1,
        street,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          building,
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        wall,
      );
      final columnWidth = building.width / 3;
      for (var y = building.top + 7; y < street - 8; y += 11) {
        for (var column = 0; column < 2; column++) {
          // Some windows are dark, so the pattern does not look uniform.
          if ((index + column + y.round()) % 3 == 0) continue;
          canvas.drawRect(
            Rect.fromLTWH(
              building.left + columnWidth * (0.7 + column) - 1,
              y,
              columnWidth * 0.55,
              5,
            ),
            window,
          );
        }
      }
      left += size.width * widthFactor;
    }

    canvas.drawRect(
      Rect.fromLTRB(0, street, size.width, size.height),
      Paint()..color = Color.lerp(dark, Colors.black, 0.45)!,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.light != light || oldDelegate.dark != dark;
}
