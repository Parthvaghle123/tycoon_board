import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';

class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.isPrimary = false,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  /// Purple gradient style instead of solid white.
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final foreground = isPrimary ? Colors.white : AppColors.navy;
    final radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: isPrimary ? null : Colors.white,
          gradient: isPrimary
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.purpleLight, AppColors.purpleDark],
                )
              : null,
          border: isPrimary
              ? Border.all(color: Colors.white.withValues(alpha: 0.18))
              : null,
          boxShadow: [
            BoxShadow(
              color: isPrimary
                  ? AppColors.purple.withValues(alpha: 0.4)
                  : Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            enableFeedback: false,
            onTap: GameSounds.onTap(onPressed),
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(width: 32, child: Center(child: icon)),
                  ),
                  // Equal insets keep the label centred on the button.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: isLoading
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: foreground,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: foreground),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
