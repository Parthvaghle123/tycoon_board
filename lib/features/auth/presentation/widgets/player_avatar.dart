import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/app_user.dart';

/// The account photo, or the first letter of the name when there is none.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.user, this.size = 52});

  final AppUser user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = Container(
      color: AppColors.lilac,
      alignment: Alignment.center,
      child: user.isGuest
          ? Icon(
              Icons.person_rounded,
              color: AppColors.purple,
              size: size * 0.62,
            )
          : Text(
              user.label.characters.first.toUpperCase(),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: AppColors.purple, fontSize: size * 0.39),
            ),
    );

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.34),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.34 - 2),
          child: user.photoUrl == null
              ? initial
              : Image.network(
                  user.photoUrl!,
                  fit: BoxFit.cover,
                  frameBuilder: (_, child, frame, _) =>
                      frame == null ? initial : child,
                  errorBuilder: (_, _, _) => initial,
                ),
        ),
      ),
    );
  }
}
