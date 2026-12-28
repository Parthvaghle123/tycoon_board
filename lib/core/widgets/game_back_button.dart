import 'package:material_ui/material_ui.dart';

import '../audio/game_sounds.dart';
import 'primary_button.dart';
import 'raised_frame.dart';

/// Square back button that looks and sinks like a [PrimaryButton].
class GameBackButton extends StatefulWidget {
  const GameBackButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Back',
  });

  /// Height of the raised part. The edge and shadow below it add [depth].
  static const size = 48.0;
  static const depth = edge + shadow;
  static const edge = 5.0;
  static const shadow = 2.0;
  static const radius = 16.0;
  static const rimWidth = 3.0;

  final VoidCallback onPressed;
  final String tooltip;

  @override
  State<GameBackButton> createState() => _GameBackButtonState();
}

class _GameBackButtonState extends State<GameBackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: SizedBox(
        width: GameBackButton.size,
        height: GameBackButton.size + GameBackButton.depth,
        child: RaisedFrame(
          radius: GameBackButton.radius,
          rimWidth: GameBackButton.rimWidth,
          edge: GameBackButton.edge,
          shadow: GameBackButton.shadow,
          sink: _pressed ? 3 : 0,
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(
                  GameBackButton.radius - GameBackButton.rimWidth,
                ),
                enableFeedback: false,
                onTap: GameSounds.onTap(widget.onPressed),
                onHighlightChanged: (value) => setState(() => _pressed = value),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 28,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: PrimaryButtonStyle.blue.outline,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
