import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/player_pawn.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'bank_painter.dart';
import 'board_tile_view.dart';
import 'start_bonus_badge.dart';

/// The square board: 28 tiles around the bank, with the players' pawns.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.game,
    required this.size,
    required this.onCityTap,
  });

  static const _tilesPerSide = 8;
  static const _padding = 5.0;
  static const _gap = 1.5;
  static const _edge = 6.0;

  final GameState game;

  /// Called with the index of the tapped city.
  final ValueChanged<int> onCityTap;

  /// Width of the board. Its 3D edge adds [_edge] to the height.
  final double size;

  double get _cell => (size - _padding * 2) / _tilesPerSide;

  /// Column and row of a tile; the path runs clockwise from the bottom left.
  static (int, int) _cellOf(int index) {
    const last = _tilesPerSide - 1;
    final step = index % last;
    return switch (index ~/ last) {
      0 => (0, last - step),
      1 => (step, 0),
      2 => (last, step),
      _ => (last - step, last),
    };
  }

  Offset _topLeftOf(int index) {
    final (column, row) = _cellOf(index);
    return Offset(_padding + column * _cell, _padding + row * _cell);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(bottom: _edge),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FD),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          const BoxShadow(color: Color(0x805C7CFF), blurRadius: 34),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 14),
          ),
          const BoxShadow(color: Color(0xFF93A1BB), offset: Offset(0, _edge)),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            left: _padding + _cell + 5,
            top: _padding + _cell + 5,
            right: _padding + _cell + 5,
            bottom: _padding + _cell + 5,
            child: const _Center(),
          ),
          for (final (index, tile) in boardTiles.indexed)
            Positioned(
              left: _topLeftOf(index).dx + _gap / 2,
              top: _topLeftOf(index).dy + _gap / 2,
              child: BoardTileView(
                tile: tile,
                size: _cell - _gap,
                isHighlighted: game.currentPlayer.position == index,
                ownerIndex: game.ownerOf(index),
                level: game.levelOf(index),
                rent: game.rentOf(index),
                onTap: () => onCityTap(index),
              ),
            ),
          for (var i = 0; i < game.players.length; i++) _buildPawn(i),
          if (game.event is StartBonusPaid)
            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: EdgeInsets.all(_cell + _padding * 2),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: StartBonusBadge(
                        playerName: game.currentPlayer.name,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPawn(int playerIndex) {
    final position = game.players[playerIndex].position;
    final sharing = [
      for (final (index, player) in game.players.indexed)
        if (player.position == position) index,
    ];

    // Pawns on the same tile are smaller and stand in a 2 x 2 group.
    final isAlone = sharing.length == 1;
    final height = _cell * (isAlone ? 0.86 : 0.62);
    final width = height * 0.58;
    final slot = sharing.indexOf(playerIndex);
    final offset = isAlone
        ? Offset((_cell - width) / 2, -_cell * 0.02)
        : Offset(
            _cell * (slot.isEven ? 0.3 : 0.7) - width / 2,
            _cell * (slot < 2 ? -0.06 : 0.36),
          );
    final target = _topLeftOf(position) + offset;

    return AnimatedPositioned(
      key: ValueKey('pawn-$playerIndex'),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      left: target.dx,
      top: target.dy,
      child: IgnorePointer(
        child: PlayerPawn(playerIndex: playerIndex, height: height),
      ),
    );
  }
}

class _Center extends StatelessWidget {
  const _Center();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      gradient: const RadialGradient(
        radius: 0.8,
        colors: [Color(0xFFC9DFF0), Color(0xFFA3C3DD)],
      ),
      border: Border.all(color: const Color(0xFF93B4D0)),
    ),
    child: const Padding(
      padding: EdgeInsets.all(8),
      child: CustomPaint(painter: BankPainter()),
    ),
  );
}
