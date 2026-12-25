import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/night_background.dart';
import '../../../auth/domain/app_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../quick_play/presentation/pages/quick_play_page.dart';
import '../widgets/home_dashboard.dart';
import '../widgets/settings_sheet.dart';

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
          body: NightBackground(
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
                onSettings: () => _openSettings(context, ref),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context, WidgetRef ref) async {
    final signOut = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SettingsSheet(user: user),
    );
    if ((signOut ?? false) && context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }
}
