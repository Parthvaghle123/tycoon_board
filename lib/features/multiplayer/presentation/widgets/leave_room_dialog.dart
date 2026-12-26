import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/primary_button.dart';

/// Closes with true when the player wants to leave the lobby.
class LeaveRoomDialog extends StatelessWidget {
  const LeaveRoomDialog({super.key, required this.isHost});

  final bool isHost;

  @override
  Widget build(BuildContext context) => GamePopup(
    title: 'Leave room?',
    child: Column(
      children: [
        Text(
          isHost
              ? 'The room then closes for everyone.'
              : 'Your seat then becomes free.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Stay',
          onPressed: () => Navigator.pop(context, false),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'Leave',
          icon: Icons.logout_rounded,
          style: PrimaryButtonStyle.red,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
}
