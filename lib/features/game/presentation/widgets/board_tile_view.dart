import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/board_tile.dart';
import 'city_colors.dart';
import 'utility_icons.dart';

/// One square of the board, drawn to fill its cell of [size].
class BoardTileView extends StatelessWidget {
  const BoardTileView({
    super.key,
    required this.tile,
    required this.size,
    required this.isHighlighted,
    this.ownerIndex,
    this.level = 0,
    this.rent = 0,
    this.onTap,
  });

  final BoardTile tile;
  final double size;

  /// Whether the current player is on this tile.
  final bool isHighlighted;

  /// Player who owns the city. The tile takes on their colour.
  final int? ownerIndex;

  /// Upgrades of an owned city, and the rent they lead to.
  final int level;
  final int rent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.1),
        border: Border.all(
          color: isHighlighted
              ? AppColors.gold
              : AppColors.gold.withValues(alpha: 0),
          width: size * 0.07,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.1),
        child: switch (tile.type) {
          TileType.city => _buildCity(),
          _ when tile.type.isCorner => _buildCorner(),
          _ => _buildUtility(),
        },
      ),
    );
  }

  Widget _buildCity() {
    final (light, dark) = cityGroupColors[tile.group]!;
    final owner = ownerIndex;
    final name = _label(
      tile.name.toUpperCase().replaceAll(' ', '\n'),
      Colors.white,
      level > 0 && tile.name.contains(' ') ? 0.17 : 0.21,
    );

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            // The strip keeps the group's colour, so groups stay readable.
            Expanded(
              flex: 36,
              child: Container(
                width: double.infinity,
                color: light,
                child: owner == null
                    ? _label('\$${tile.price}', Colors.white, 0.24)
                    : _buildRent(),
              ),
            ),
            Expanded(
              flex: 64,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: owner == null ? dark : playerColors[owner].$2,
                  border: owner == null
                      ? null
                      : Border(
                          top: BorderSide(
                            color: Colors.white,
                            width: size * 0.04,
                          ),
                        ),
                ),
                child: level == 0
                    ? name
                    : Column(
                        children: [
                          Expanded(child: Center(child: name)),
                          _buildLevel(),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRent() => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      children: [
        Icon(Icons.home_rounded, color: Colors.white, size: size * 0.26),
        _label('\$$rent', Colors.white, 0.24),
      ],
    ),
  );

  Widget _buildLevel() => Padding(
    padding: EdgeInsets.only(bottom: size * 0.07),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < level; i++)
          Icon(Icons.star_rounded, color: AppColors.gold, size: size * 0.23),
      ],
    ),
  );

  Widget _buildUtility() {
    final owner = ownerIndex;
    final textColor = owner == null ? const Color(0xFF39760F) : Colors.white;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          color: owner == null
              ? const Color(0xFFE6F1FA)
              : playerColors[owner].$2,
          child: Column(
            children: [
              Expanded(
                flex: 28,
                child: _label(tile.name.toUpperCase(), textColor, 0.18),
              ),
              Expanded(
                flex: 42,
                child: Container(
                  width: size * 0.6,
                  decoration: owner == null
                      ? null
                      : BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(size * 0.1),
                        ),
                  child: FittedBox(
                    child: _TileIcon(type: tile.type, size: size),
                  ),
                ),
              ),
              Expanded(
                flex: 30,
                child: owner == null
                    ? _label('\$${tile.price}', const Color(0xFF1F3B57), 0.22)
                    : _buildRent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCorner() {
    // The chance corner is a plain question-mark card, as on the design.
    if (tile.type == TileType.chance) {
      return Center(
        child: Container(
          width: size * 0.66,
          height: size * 0.76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFDDE5F1),
            borderRadius: BorderRadius.circular(size * 0.14),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x40000000), blurRadius: 2),
            ],
          ),
          child: _label('?', const Color(0xFF37415C), 0.6),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          flex: 62,
          child: _TileIcon(type: tile.type, size: size),
        ),
        Expanded(
          flex: 38,
          child: Container(
            width: double.infinity,
            margin: EdgeInsets.fromLTRB(
              size * 0.05,
              0,
              size * 0.05,
              size * 0.08,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF7C8AA5),
              borderRadius: BorderRadius.circular(size),
            ),
            child: _label(tile.name.toUpperCase(), Colors.white, 0.2),
          ),
        ),
      ],
    );
  }

  /// Text sized relative to the tile, shrunk if it is still too wide.
  Widget _label(String text, Color color, double relativeSize) => Padding(
    padding: EdgeInsets.symmetric(horizontal: size * 0.05),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: color,
          fontSize: size * relativeSize,
          height: 1.05,
          fontWeight: FontWeight.w800,
          fontVariations: const [FontVariation.weight(800)],
        ),
      ),
    ),
  );
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.type, required this.size});

  final TileType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (type == TileType.start) return _buildStartDiscs();

    final (icon, light, dark) = switch (type) {
      TileType.harbor => (
        utilityIcons[TileType.harbor]!,
        const Color(0xFF3F9BF0),
        const Color(0xFFE8692B),
      ),
      TileType.railway => (
        utilityIcons[TileType.railway]!,
        const Color(0xFFF0584A),
        const Color(0xFFA81C24),
      ),
      TileType.airport => (
        utilityIcons[TileType.airport]!,
        const Color(0xFFFFA94A),
        const Color(0xFFE0671C),
      ),
      TileType.electricity => (
        utilityIcons[TileType.electricity]!,
        const Color(0xFFFFD54F),
        const Color(0xFFF09A12),
      ),
      TileType.jail => (
        Icons.local_police_rounded,
        const Color(0xFF5AA9F7),
        const Color(0xFF1F5FBF),
      ),
      _ => (
        Icons.gavel_rounded,
        const Color(0xFF9A5A2E),
        const Color(0xFF55290F),
      ),
    };
    final iconSize = size * 0.56;

    return Center(
      child: Stack(
        children: [
          Transform.translate(
            offset: Offset(0, size * 0.035),
            child: Icon(icon, size: iconSize, color: const Color(0x4D1B2145)),
          ),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [light, dark],
              stops: const [0.35, 0.8],
            ).createShader(bounds),
            child: Icon(icon, size: iconSize, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildStartDiscs() {
    Widget disc(Color color) => Container(
      width: size * 0.36,
      height: size * 0.36,
      margin: EdgeInsets.all(size * 0.03),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: const Color(0xFFEFF2F8), width: size * 0.06),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFA9B4C8),
            offset: Offset(0, size * 0.05),
          ),
        ],
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [disc(const Color(0xFFEA3E2B)), disc(const Color(0xFFF58A3C))],
    );
  }
}
