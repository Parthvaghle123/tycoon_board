import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/night_background.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/ribbon_panel.dart';
import '../../../auth/domain/app_user.dart';
import '../../../auth/presentation/widgets/player_avatar.dart';
import '../providers/stats_providers.dart';
import '../widgets/stats_board.dart';

/// Who is signed in, and how their games went.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Scaffold(
          body: NightBackground(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      const PageHeader(title: 'Profile'),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
                          child: Column(
                            children: [
                              RibbonPanel(
                                title: user.label,
                                isCompact: true,
                                child: _Account(user: user),
                              ),
                              const SizedBox(height: 18),
                              RibbonPanel(
                                title: 'Your Stats',
                                child: StatsBoard(
                                  stats: ref.watch(gameStatsProvider),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _Account extends StatelessWidget {
  const _Account({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        PlayerAvatar(user: user, size: 56),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.isGuest ? 'Guest account' : 'Google account',
                style: textTheme.titleLarge,
              ),
              if (user.isGuest)
                Text(
                  'Signing out loses this account and its stats.',
                  style: textTheme.bodyMedium,
                )
              else if (user.email case final email?)
                // Long addresses shrink to stay on one line.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(email, maxLines: 1, style: textTheme.bodyMedium),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
