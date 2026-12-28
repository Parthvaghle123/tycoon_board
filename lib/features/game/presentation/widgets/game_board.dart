import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import 'board_camera.dart';
import 'board_painters.dart';
import 'board_tile_view.dart';
import 'start_bonus_badge.dart';
import 'upgrade_badge.dart';

/// The board in 3D: 28 raised tiles around the bank, with the players' pawns.
/// Dragging sideways turns it all the way round; dragging up or down tilts it.
/// Two fingers zoom, and while it is zoomed in, dragging moves it.
class GameBoard extends StatefulWidget {
  const GameBoard({
    super.key,
    required this.game,
    required this.size,
    required this.onCityTap,
    this.bonusKey,
  });

  final GameState game;

  /// Width and height of the space for the board.
  final double size;

  /// Called with the index of the tapped city.
  final ValueChanged<int> onCityTap;

  /// Finds the badge of the START bonus while it is there.
  final GlobalKey? bonusKey;

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> with TickerProviderStateMixin {
  // Sizes on the board, which is 1 wide.
  static const _tilesPerSide = 8;
  static const _padding = 0.016;
  static const _cell = (1 - _padding * 2) / _tilesPerSide;
  static const _tileWidth = _cell - 0.008;
  static const _tileHeight = 0.024;
  static const _centerWidth = 1 - (_padding + _cell) * 2 - 0.02;

  static const _defaultTilt = 0.58;

  late final _yaw = AnimationController.unbounded(vsync: this, value: -0.6);
  late final _tilt = AnimationController.unbounded(vsync: this, value: 0.25);
  late final _walk = AnimationController(vsync: this, value: 1);
  late final _zoom = AnimationController.unbounded(vsync: this, value: 1);

  /// How far the zoomed board is moved, in pixels.
  final _pan = ValueNotifier(Offset.zero);
  late final _view = Listenable.merge([_yaw, _tilt, _walk, _zoom, _pan]);

  double _zoomAtStart = 1;
  bool _isPinch = false;

  /// Quarter turns of the board, so that the tiles can turn back to face the
  /// viewer.
  final _quarters = ValueNotifier(0);

  /// Where the pawns come from and where they are going.
  late List<Offset> _from = _pawnTargets();
  late List<Offset> _to = _from;

  @override
  void initState() {
    super.initState();
    _yaw.addListener(
      () => _quarters.value = (_yaw.value / (math.pi / 2)).round(),
    );
    // Swings into place, which shows that the board can turn.
    _moveTo(yaw: 0, milliseconds: 1100);
  }

  @override
  void didUpdateWidget(GameBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targets = _pawnTargets();
    var longest = 0.0;
    for (var i = 0; i < targets.length; i++) {
      longest = math.max(longest, (targets[i] - _to[i]).distance);
    }
    if (longest == 0) return;
    _from = [for (var i = 0; i < targets.length; i++) _pawnAt(i)];
    _to = targets;
    _walk
      // A step has to end before the next one; "?" sends pawns further.
      ..duration = Duration(milliseconds: longest > _cell * 1.5 ? 550 : 200)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _yaw.dispose();
    _tilt.dispose();
    _walk.dispose();
    _zoom.dispose();
    _pan.dispose();
    _quarters.dispose();
    super.dispose();
  }

  void _moveTo({required double yaw, required int milliseconds}) {
    final duration = Duration(milliseconds: milliseconds);
    _yaw.animateTo(yaw, duration: duration, curve: Curves.easeOutCubic);
    _tilt.animateTo(
      _defaultTilt,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  /// Back to the side with START, without unwinding whole turns.
  void _resetView() {
    _moveTo(
      yaw: (_yaw.value / (2 * math.pi)).round() * 2 * math.pi,
      milliseconds: 500,
    );
    _unzoom();
  }

  /// The camera brings the board back to the middle on the way.
  void _unzoom() => _zoom.animateTo(
    1,
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
  );

  BoardCamera _camera() => BoardCamera(
    yaw: _yaw.value,
    tilt: _tilt.value,
    zoom: _zoom.value,
    pan: _pan.value,
    view: Size.square(widget.size),
  );

  /// Also called when a finger is added or lifted.
  void _onGestureStart(ScaleStartDetails details) {
    _yaw.stop();
    _tilt.stop();
    _zoom.stop();
    _pan.value = _camera().pan;
    _zoomAtStart = _zoom.value;
    _isPinch = details.pointerCount > 1;
  }

  void _onGestureUpdate(ScaleUpdateDetails details) {
    if (_isPinch || _zoom.value > 1) {
      _zoomAndMove(details);
    } else {
      _turn(details.focalPointDelta);
    }
  }

  void _onGestureEnd(ScaleEndDetails details) {
    // Nearly the usual size is meant to be the usual size.
    if (_isPinch && (_zoom.value - 1).abs() < 0.08) _unzoom();
    if (!_isPinch && _zoom.value <= 1) _spinOn(details.velocity);
  }

  /// Keeps what is between the fingers there.
  void _zoomAndMove(ScaleUpdateDetails details) {
    final zoom = (_zoomAtStart * details.scale).clamp(
      BoardCamera.minZoom,
      BoardCamera.maxZoom,
    );
    final focus =
        details.localFocalPoint - Size.square(widget.size).center(Offset.zero);
    final before = focus - details.focalPointDelta;
    final pan = focus - (before - _pan.value) * (zoom / _zoom.value);
    _zoom.value = zoom;
    _pan.value = pan;
    _pan.value = _camera().pan;
  }

  void _turn(Offset delta) {
    _yaw.value -= delta.dx / widget.size * 2.4;
    _tilt.value = (_tilt.value - delta.dy / widget.size * 1.8).clamp(
      BoardCamera.minTilt,
      BoardCamera.maxTilt,
    );
  }

  /// Lets the board spin on for a moment.
  void _spinOn(Velocity velocity) {
    final speed = -velocity.pixelsPerSecond.dx / widget.size * 2.4;
    if (speed.abs() < 0.3) return;
    _yaw.animateWith(
      FrictionSimulation(
        0.03,
        _yaw.value,
        speed.clamp(-9, 9),
        tolerance: const Tolerance(velocity: 0.02, distance: 0.002),
      ),
    );
  }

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

  static Offset _centerOf(int index) {
    final (column, row) = _cellOf(index);
    double at(int cell) => _padding + (cell + 0.5) * _cell - 0.5;
    return Offset(at(column), at(row));
  }

  List<int> _sharing(int playerIndex) {
    final players = widget.game.players;
    return [
      for (final (index, player) in players.indexed)
        if (player.position == players[playerIndex].position) index,
    ];
  }

  /// Pawns on the same tile stand in a 2 x 2 group.
  List<Offset> _pawnTargets() => [
    for (final (index, player) in widget.game.players.indexed)
      switch (_sharing(index)) {
        [_] => _centerOf(player.position) + const Offset(0, _cell * 0.12),
        final sharing => switch (sharing.indexOf(index)) {
          final slot =>
            _centerOf(player.position) +
                Offset(
                  _cell * (slot.isEven ? -0.23 : 0.23),
                  _cell * (slot < 2 && sharing.length > 2 ? -0.16 : 0.24),
                ),
        },
      },
  ];

  Offset _pawnAt(int index) => Offset.lerp(
    _from[index],
    _to[index],
    Curves.easeInOut.transform(_walk.value),
  )!;

  List<PawnPlace> _pawns() => [
    for (var i = 0; i < _to.length; i++)
      (
        playerIndex: i,
        at: _pawnAt(i),
        // Moving pawns hop; a pawn that only makes room does so too, lower.
        lift:
            math.sin(_walk.value * math.pi) *
            math.min((_to[i] - _from[i]).distance * 0.4, 0.09),
        height: _cell * (_sharing(i).length == 1 ? 1.2 : 0.95),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final size = widget.size;
    final touchSlop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    final tiles = [
      for (final (index, tile) in boardTiles.indexed)
        (
          center: _centerOf(index),
          color: BoardTileView.colorOf(tile, game.ownerOf(index)),
          type: tile.type,
        ),
    ];

    // Upgrades are bought before the roll.
    final upgradeable = [
      if (game.canRollHere)
        for (final index in game.currentPlayer.cities.keys)
          if (game.canUpgrade(index)) index,
    ];

    return SizedBox.square(
      dimension: size,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          _BoardGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<_BoardGestureRecognizer>(
                _BoardGestureRecognizer.new,
                (recognizer) => recognizer
                  ..onStart = _onGestureStart
                  ..onUpdate = _onGestureUpdate
                  ..onEnd = _onGestureEnd
                  // Pans need twice this distance. Halved, they win from the
                  // scrolling of the page on small screens.
                  ..gestureSettings = DeviceGestureSettings(
                    touchSlop: touchSlop / 2,
                  ),
              ),
        },
        child: AnimatedBuilder(
          animation: _view,
          // The tops of the tiles do not change while the board moves.
          child: RepaintBoundary(child: _buildTiles()),
          builder: (context, tops) {
            final camera = _camera();
            final board = Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: BoardBasePainter(
                      camera: camera,
                      tiles: tiles,
                      tileWidth: _tileWidth,
                      tileHeight: _tileHeight,
                      centerWidth: _centerWidth,
                    ),
                  ),
                ),
                Transform(
                  transform: camera.surface(size, _tileHeight),
                  child: tops,
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: BoardPiecesPainter(
                        camera: camera,
                        pawns: _pawns(),
                        tiles: tiles,
                        tileWidth: _tileWidth,
                        tileHeight: _tileHeight,
                      ),
                    ),
                  ),
                ),
                for (final index in upgradeable)
                  _buildUpgradeBadge(index, camera),
              ],
            );
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Zoomed in, it must not cover the rest of the page.
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: camera.zoom > 1 ? Clip.antiAlias : Clip.none,
                  child: board,
                ),
                if (game.event is StartBonusPaid)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Padding(
                        padding: EdgeInsets.all(size * 0.26),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: StartBonusBadge(
                              key: widget.bonusKey,
                              playerIndex: game.currentIndex,
                              playerName: game.currentPlayer.name,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_isTurned) _buildResetButton(),
              ],
            );
          },
        ),
      ),
    );
  }

  /// On the inner edge of the tile, where it hides neither the name nor the
  /// rent.
  Widget _buildUpgradeBadge(int index, BoardCamera camera) {
    final inwards = switch (index ~/ (_tilesPerSide - 1)) {
      0 => const Offset(1, 0),
      1 => const Offset(0, 1),
      2 => const Offset(-1, 0),
      _ => const Offset(0, -1),
    };
    final at = _centerOf(index) + inwards * (_cell * 0.77);
    final top = (at.dx, at.dy, _tileHeight);
    final tileSize = _tileWidth * camera.scaleAt(top);
    final badgeSize = math.max(tileSize * 0.52, 20.0);

    return Positioned.fromRect(
      key: ValueKey('upgrade-$index'),
      rect: Rect.fromCircle(center: camera.project(top), radius: badgeSize / 2),
      child: UpgradeBadge(
        cityName: boardTiles[index].name,
        size: badgeSize,
        onTap: () => widget.onCityTap(index),
      ),
    );
  }

  /// Whether the player has moved the board out of its usual place.
  bool get _isTurned =>
      !_yaw.isAnimating &&
      !_tilt.isAnimating &&
      !_zoom.isAnimating &&
      ((_zoom.value - 1).abs() > 0.01 ||
          math.sin(_yaw.value / 2).abs() > 0.01 ||
          (_tilt.value - _defaultTilt).abs() > 0.01);

  Widget _buildResetButton() => Positioned(
    top: 0,
    right: 0,
    child: IconButton(
      tooltip: 'Reset view',
      enableFeedback: false,
      onPressed: GameSounds.onTap(_resetView),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: Colors.white,
        side: const BorderSide(color: AppColors.buttonRim, width: 2),
        fixedSize: const Size.square(36),
        padding: EdgeInsets.zero,
        iconSize: 22,
      ),
      icon: const Icon(Icons.threed_rotation_rounded),
    ),
  );

  Widget _buildTiles() {
    final game = widget.game;
    final size = widget.size;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          for (final (index, tile) in boardTiles.indexed)
            Positioned.fromRect(
              rect: Rect.fromCircle(
                center: (_centerOf(index) + const Offset(0.5, 0.5)) * size,
                radius: _tileWidth * size / 2,
              ),
              child: ValueListenableBuilder(
                valueListenable: _quarters,
                builder: (context, quarters, child) => AnimatedRotation(
                  turns: -quarters / 4,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeInOut,
                  child: child,
                ),
                child: BoardTileView(
                  tile: tile,
                  size: _tileWidth * size,
                  isHighlighted: game.currentPlayer.position == index,
                  ownerIndex: game.ownerOf(index),
                  level: game.levelOf(index),
                  rent: game.rentOf(index),
                  onTap: () => widget.onCityTap(index),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Takes two fingers at once, before they scroll the page or tap a tile.
class _BoardGestureRecognizer extends ScaleGestureRecognizer {
  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerDownEvent && pointerCount > 1) {
      resolve(GestureDisposition.accepted);
    }
  }
}
