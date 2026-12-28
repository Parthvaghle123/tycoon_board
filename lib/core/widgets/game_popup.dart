import 'package:material_ui/material_ui.dart';

import '../audio/game_sounds.dart';
import 'ribbon_panel.dart';

/// Gold-framed popup with a ribbon title. Show it with [showDialog].
class GamePopup extends StatelessWidget {
  const GamePopup({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
    this.corner,
  });

  final String title;
  final Widget child;

  /// Shows a close button when set.
  final VoidCallback? onClose;

  /// Shown in the top right corner when there is no close button.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                RibbonPanel(title: title, child: child),
                Positioned(
                  top: 4,
                  right: 0,
                  child: onClose == null
                      ? corner ?? const SizedBox.shrink()
                      : _CloseButton(onPressed: onClose!),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF7A6B), Color(0xFFD42C36)],
      ),
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: const [
        BoxShadow(color: Color(0xFF7D1220), offset: Offset(0, 4)),
      ],
    ),
    child: IconButton(
      tooltip: 'Close',
      enableFeedback: false,
      onPressed: GameSounds.onTap(onPressed),
      icon: const Icon(Icons.close_rounded, color: Colors.white),
    ),
  );
}
