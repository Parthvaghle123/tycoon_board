import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/primary_button.dart';

/// What the user can do with their account on the settings page.
enum AccountAction { logOut, delete }

/// Asks before an [AccountAction]. Closes with true to go ahead.
class AccountActionDialog extends StatelessWidget {
  const AccountActionDialog({
    super.key,
    required this.action,
    required this.isGuest,
  });

  final AccountAction action;
  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    final (title, message, confirm, icon) = switch (action) {
      AccountAction.logOut => (
        'Log out?',
        isGuest
            ? 'This guest account and its stats will be lost forever.'
            : 'You can log in again at any time.',
        'Yes, Log Out',
        Icons.logout_rounded,
      ),
      AccountAction.delete => (
        'Delete account?',
        'Your account and its stats will be deleted forever. '
            'This cannot be undone.',
        'Yes, Delete',
        Icons.delete_forever_rounded,
      ),
    };

    return GamePopup(
      title: title,
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: action == AccountAction.delete ? 'Keep Account' : 'Stay',
            onPressed: () => Navigator.pop(context, false),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: confirm,
            icon: icon,
            style: PrimaryButtonStyle.red,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
  }
}
