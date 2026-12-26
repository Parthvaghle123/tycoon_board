import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/night_background.dart';
import '../../../auth/domain/app_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../multiplayer/presentation/pages/multiplayer_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../profile/presentation/providers/stats_providers.dart';
import '../../../quick_play/presentation/pages/quick_play_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../settings/presentation/widgets/account_action_dialog.dart';
import '../widgets/home_dashboard.dart';

/// Main menu shown once the user is signed in.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authControllerProvider, (_, next) {
      if (next.message case final message?) showAppMessage(context, message);
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // The cards have a fixed size, so limit how far the text can grow.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Scaffold(
          body: Stack(
            children: [
              NightBackground(
                child: SafeArea(
                  child: HomeDashboard(
                    user: user,
                    onComingSoon: (feature) =>
                        showAppMessage(context, '$feature is coming soon.'),
                    onQuickPlay: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QuickPlayPage(),
                      ),
                    ),
                    onMultiplayer: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MultiplayerPage(user: user),
                      ),
                    ),
                    onProfile: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProfilePage(user: user),
                      ),
                    ),
                    onSettings: () => _openSettings(context, ref),
                  ),
                ),
              ),
              // Logging out and deleting the account take a moment.
              if (ref.watch(
                authControllerProvider.select((auth) => auth.isBusy),
              ))
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0xB3000000),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.gold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context, WidgetRef ref) async {
    final action = await Navigator.of(context).push(
      MaterialPageRoute<AccountAction>(
        builder: (_) => SettingsPage(user: user),
      ),
    );
    if (action == null || !context.mounted) return;

    final auth = ref.read(authControllerProvider.notifier);
    switch (action) {
      case AccountAction.logOut:
        await auth.signOut();
      case AccountAction.delete:
        // This page is replaced as soon as the account is gone.
        final stats = ref.read(statsRepositoryProvider);
        if (await auth.deleteAccount()) await stats.delete(user.id);
    }
  }
}
