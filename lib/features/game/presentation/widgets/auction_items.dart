import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/player_pawn.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/board_tile.dart';
import '../../domain/game_state.dart';
import '../providers/game_providers.dart';
import 'city_colors.dart';
import 'turn_clock.dart';
import 'utility_icons.dart';

const _cream = Color(0xFFFFF6DF);
const _brown = Color(0xFF4A2508);
const _slotRadius = 14.0;

/// Shows the active player their own boxes as title deeds. Closes with the
/// board index of the one they put up.
class AddItemDialog extends ConsumerStatefulWidget {
  const AddItemDialog({
    super.key,
    required this.game,
    required this.playerIndex,
  });

  final GameState game;
  final int playerIndex;

  @override
  ConsumerState<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends ConsumerState<AddItemDialog> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final cities = game.players[widget.playerIndex].cities.keys.toList()
      ..sort();
    // The time of this player may run out while they choose. When the whole
    // auction ends, the page closes all popups.
    ref.listen(gameControllerProvider(game.setup), (_, next) {
      if (next.phase == TurnPhase.auction &&
          next.auction?.activeIndex != widget.playerIndex &&
          (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.pop(context);
      }
    });

    return GamePopup(
      title: 'Add Item',
      corner: TurnClock(setup: game.setup),
      child: Column(
        children: [
          _buildOwner(context, cities.length),
          const SizedBox(height: 12),
          if (cities.isEmpty)
            _buildEmpty(context)
          else
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final city in cities)
                    SizedBox(
                      width: (constraints.maxWidth - 10) / 2,
                      child: BoxDeed(
                        tileIndex: city,
                        game: game,
                        isSelected: city == _selected,
                        onTap: () => setState(() => _selected = city),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Close',
                  icon: Icons.close_rounded,
                  style: PrimaryButtonStyle.red,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              if (cities.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Opacity(
                    opacity: _selected == null ? 0.45 : 1,
                    child: PrimaryButton(
                      label: 'Add',
                      icon: Icons.check_rounded,
                      style: PrimaryButtonStyle.green,
                      onPressed: _selected == null
                          ? null
                          : () => Navigator.pop(context, _selected),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Whose boxes these are.
  Widget _buildOwner(BuildContext context, int count) {
    final (light, dark) = playerColors[widget.playerIndex];
    final name = widget.game.players[widget.playerIndex].name;
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
      height: 1.1,
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x80000000), offset: Offset(0, 1.5))],
    );

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(light, dark, 0.45)!, dark],
        ),
        border: Border.all(color: Colors.white54, width: 1.5),
      ),
      child: Row(
        children: [
          PlayerPawn(playerIndex: widget.playerIndex, height: 38),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                name == 'You' ? 'Your boxes' : "$name's boxes",
                style: style,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0x73060A20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('$count', style: style),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0x80090C2C),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x33FFFFFF), width: 1.5),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.location_city_rounded,
          size: 54,
          color: Colors.white38,
        ),
        const SizedBox(height: 6),
        Text(
          'Nothing to add yet. Buy a box on the board first.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}

/// Title deed of a bought box: its name in the colour of its group, its value
/// and the rent it brings in now.
class BoxDeed extends StatelessWidget {
  const BoxDeed({
    super.key,
    required this.tileIndex,
    required this.game,
    this.isSelected = false,
    this.onTap,
  });

  final int tileIndex;
  final GameState game;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tile = boardTiles[tileIndex];
    final (light, dark) = cityGroupColors[tile.group]!;
    final level = game.levelOf(tileIndex);
    final style = Theme.of(context).textTheme.titleSmall;

    final deed = Container(
      height: 92,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.gold : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.buttonEdge
                : Color.lerp(dark, Colors.black, 0.45)!,
            offset: const Offset(0, 5),
          ),
          if (isSelected)
            const BoxShadow(color: Color(0x99FFC42E), blurRadius: 14),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: ColoredBox(
          color: _cream,
          child: Column(
            children: [
              Container(
                height: 34,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [light, dark],
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      if (utilityIcons[tile.type] case final icon?) ...[
                        Icon(icon, size: 19, color: Colors.white),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        tile.name,
                        style: style?.copyWith(
                          fontSize: 17,
                          height: 1.1,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              color: Color(0x99000000),
                              offset: Offset(0, 1.5),
                            ),
                          ],
                        ),
                      ),
                      for (var star = 0; star < level; star++)
                        const Icon(
                          Icons.star_rounded,
                          size: 17,
                          color: AppColors.gold,
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLine(
                        'Value',
                        game.purchasePriceOf(tileIndex),
                        style,
                      ),
                      _buildLine('Rent', game.rentOf(tileIndex), style),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      child: GestureDetector(
        onTap: GameSounds.onTap(onTap),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            deed,
            if (isSelected)
              Positioned(
                top: -7,
                right: -5,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF27A84A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLine(String label, int amount, TextStyle? style) => Flexible(
    child: Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: style?.copyWith(
                height: 1.2,
                color: const Color(0xFF9A7B52),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              formatMoney(amount),
              style: style?.copyWith(fontSize: 16, height: 1.2, color: _brown),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Place for a box in the auction. Without [onTap] it is locked, as it belongs
/// to a player who cannot act now.
class AddItemSlot extends StatelessWidget {
  const AddItemSlot({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isOpen = onTap != null;
    return Semantics(
      button: isOpen,
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(
          isOpen ? AppColors.buttonRim : Colors.white24,
        ),
        child: Material(
          color: isOpen ? const Color(0x26F8D568) : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(_slotRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(_slotRadius),
            enableFeedback: false,
            onTap: GameSounds.onTap(onTap),
            child: SizedBox(
              height: 92,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: isOpen
                      ? Column(
                          children: [
                            const Icon(
                              Icons.add_circle_rounded,
                              size: 40,
                              color: AppColors.gold,
                            ),
                            Text(
                              'Add Item',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    height: 1.2,
                                    color: AppColors.buttonRim,
                                  ),
                            ),
                          ],
                        )
                      : const Icon(
                          Icons.lock_rounded,
                          size: 32,
                          color: Colors.white30,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter(this.color);

  static const _dash = 7.0;
  static const _gap = 5.0;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(_slotRadius - 1),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in border.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
