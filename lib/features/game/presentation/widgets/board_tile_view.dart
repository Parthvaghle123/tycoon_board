import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';

/// The flat top of one square of the board, drawn to fill its cell of [size].
/// It leaves room for the 3D model that stands on some tiles.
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

  /// Main colour of a tile, which its sides on the board have too.
  static Color colorOf(BoardTile tile, int? ownerIndex) {
    if (ownerIndex != null) return playerColors[ownerIndex].$2;
    return switch (tile.type) {
      TileType.start => const Color(0xFF0E9384),
      TileType.chance => AppColors.purple,
      TileType.jail => const Color(0xFF52638F),
      TileType.auction => const Color(0xFFB8407F),
      _ => Colors.white,
    };
  }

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
    final owner = ownerIndex;
    const textColor = Color(0xFF1F3B57);
    final name = _label(
      tile.name.toUpperCase().replaceAll(' ', '\n'),
      owner == null ? textColor : Colors.white,
      level > 0 && tile.name.contains(' ') ? 0.17 : 0.21,
    );

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: GameSounds.onTap(onTap),
        child: Column(
          children: [
            Expanded(
              flex: 36,
              child: Container(
                width: double.infinity,
                color: owner == null
                    ? const Color(0xFFDCE6FA)
                    : colorOf(tile, owner),
                child: owner == null
                    ? _label('\$${tile.price}', textColor, 0.25)
                    : _buildRent(),
              ),
            ),
            Expanded(
              flex: 64,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colorOf(tile, owner),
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
        onTap: GameSounds.onTap(onTap),
        child: Container(
          color: colorOf(tile, owner),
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
    final name = _label(tile.name.toUpperCase(), Colors.white, 0.2);
    return DecoratedBox(
      // A thin frame sets the corners apart from what can be bought.
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [
            Color.lerp(colorOf(tile, null), Colors.white, 0.28)!,
            colorOf(tile, null),
          ],
        ),
      ),
      child: Container(
        margin: EdgeInsets.all(size * 0.05),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.07),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.55),
            width: size * 0.015,
          ),
        ),
        child: switch (tile.type) {
          TileType.chance => Center(
            child: _label('?', AppColors.buttonRim, 0.8),
          ),
          TileType.start => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _label('START', Colors.white, 0.25),
              _label(
                'GET \$${GamePlayer.startBonus}',
                AppColors.buttonRim,
                0.2,
              ),
            ],
          ),
          // The model stands above the name.
          _ => Column(
            children: [
              const Spacer(),
              name,
              SizedBox(height: size * 0.05),
            ],
          ),
        },
      ),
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
