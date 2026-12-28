import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';

/// Green arrow on a city that its owner can upgrade now. It beats gently, so
/// that it is noticed.
class UpgradeBadge extends StatefulWidget {
  const UpgradeBadge({
    super.key,
    required this.cityName,
    required this.size,
    required this.onTap,
  });

  final String cityName;
  final double size;
  final VoidCallback onTap;

  @override
  State<UpgradeBadge> createState() => _UpgradeBadgeState();
}

class _UpgradeBadgeState extends State<UpgradeBadge>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..repeat(reverse: true);
  late final _scale = Tween(
    begin: 0.88,
    end: 1.12,
  ).animate(CurvedAnimation(parent: _beat, curve: Curves.easeInOut));

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return Semantics(
      button: true,
      label: 'Upgrade ${widget.cityName}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: GameSounds.onTap(widget.onTap),
        child: RepaintBoundary(
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF7DF09A), Color(0xFF1A9A45)],
                ),
                border: Border.all(color: Colors.white, width: size * 0.08),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0B5426),
                    offset: Offset(0, size * 0.1),
                  ),
                  const BoxShadow(color: Color(0xCC5CFF8A), blurRadius: 10),
                ],
              ),
              child: Icon(
                Icons.arrow_upward_rounded,
                color: Colors.white,
                size: size * 0.7,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
