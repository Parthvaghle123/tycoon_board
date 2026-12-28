import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/app_user.dart';
import '../../../auth/presentation/widgets/player_avatar.dart';
import '../../domain/player_stats.dart';
import 'home_icons.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    required this.stats,
    required this.onNotifications,
  });

  final AppUser user;
  final PlayerStats stats;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PlayerAvatar(user: user),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              _MemberBadge(isPro: stats.isPro),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _NotificationButton(
          hasUnread: stats.hasUnreadNotifications,
          onPressed: onNotifications,
        ),
      ],
    );
  }
}

class _MemberBadge extends StatelessWidget {
  const _MemberBadge({required this.isPro});

  final bool isPro;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isPro ? const Color(0xFFFFE9AE) : AppColors.lilac,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPro) ...[const CrownIcon(size: 16), const SizedBox(width: 4)],
            Text(
              isPro ? 'Pro Member' : 'Free Player',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.hasUnread, required this.onPressed});

  final bool hasUnread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.divider),
          ),
          child: IconButton(
            tooltip: 'Notifications',
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            style: const ButtonStyle(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            enableFeedback: false,
            onPressed: GameSounds.onTap(onPressed),
            icon: const Icon(
              Icons.notifications_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
        if (hasUnread)
          const Positioned(
            top: -2,
            right: -2,
            child: CircleAvatar(radius: 5, backgroundColor: Color(0xFFFF4B2B)),
          ),
      ],
    );
  }
}
