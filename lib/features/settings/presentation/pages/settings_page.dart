import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/night_background.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/ribbon_panel.dart';
import '../../../auth/domain/app_user.dart';
import '../providers/button_sound_provider.dart';
import '../widgets/account_action_dialog.dart';
import '../widgets/setting_switch.dart';

/// Sound, reminder and account options. Pops the [AccountAction] the user has
/// confirmed, which the home page then carries out.
///
/// TODO: The switches for music and reminders are neither saved nor connected
/// to anything yet.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _hasMusic = true;
  bool _hasReminder = false;

  Future<void> _ask(AccountAction action) async {
    final isSure = await showDialog<bool>(
      context: context,
      builder: (_) =>
          AccountActionDialog(action: action, isGuest: widget.user.isGuest),
    );
    if ((isSure ?? false) && mounted) Navigator.pop(context, action);
  }

  @override
  Widget build(BuildContext context) {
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
                      const PageHeader(title: 'Settings'),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
                          child: Column(
                            children: [
                              RibbonPanel(
                                title: 'Game',
                                child: _buildSwitches(),
                              ),
                              const SizedBox(height: 18),
                              RibbonPanel(
                                title: 'Account',
                                child: _buildAccount(),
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

  Widget _buildSwitches() => Column(
    children: [
      SettingSwitch(
        icon: Icons.music_note_rounded,
        colors: const [Color(0xFFB58BFF), Color(0xFF6A35D6)],
        label: 'Background Music',
        value: _hasMusic,
        onChanged: (value) => setState(() => _hasMusic = value),
      ),
      const SizedBox(height: 10),
      SettingSwitch(
        icon: Icons.volume_up_rounded,
        colors: const [Color(0xFF63B4FF), Color(0xFF1F5FD0)],
        label: 'Button Sound',
        value: ref.watch(buttonSoundProvider),
        onChanged: (value) =>
            ref.read(buttonSoundProvider.notifier).set(isOn: value),
      ),
      const SizedBox(height: 10),
      SettingSwitch(
        icon: Icons.notifications_active_rounded,
        colors: const [Color(0xFFFFD75E), Color(0xFFEE8F12)],
        label: 'Reminder',
        value: _hasReminder,
        onChanged: (value) => setState(() => _hasReminder = value),
      ),
    ],
  );

  Widget _buildAccount() => Column(
    children: [
      PrimaryButton(
        label: 'Log Out',
        icon: Icons.logout_rounded,
        onPressed: () => _ask(AccountAction.logOut),
      ),
      const SizedBox(height: 10),
      PrimaryButton(
        label: 'Delete Account',
        icon: Icons.delete_forever_rounded,
        style: PrimaryButtonStyle.red,
        onPressed: () => _ask(AccountAction.delete),
      ),
    ],
  );
}
