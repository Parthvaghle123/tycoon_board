import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../auth/domain/app_user.dart';
import '../../../quick_play/presentation/widgets/pawns_illustration.dart';
import '../widgets/code_boxes.dart';
import '../widgets/join_room_dialog.dart';
import '../widgets/multiplayer_scaffold.dart';
import '../widgets/room_card.dart';
import 'create_room_page.dart';
import 'lobby_page.dart';

/// Lets the player open a room for friends, or join one with its code.
class MultiplayerPage extends StatelessWidget {
  const MultiplayerPage({super.key, required this.user});

  static const _gap = 18.0;

  final AppUser user;

  void _createRoom(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => CreateRoomPage(user: user)));

  Future<void> _joinRoom(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => JoinRoomDialog(user: user),
    );
    if (code == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LobbyPage(user: user, code: code),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MultiplayerScaffold(
    title: 'Multiplayer',
    subtitle: 'Play with friends on their own phones',
    child: LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.fromLTRB(16, 8, 16, 20);
        final height = ((constraints.maxHeight - padding.vertical - _gap) / 2)
            .clamp(170.0, 300.0);

        return Center(
          child: SingleChildScrollView(
            padding: padding,
            child: Column(
              children: [
                RoomCard(
                  picture: const SizedBox(
                    width: 210,
                    height: 112,
                    child: PawnsIllustration(count: 4),
                  ),
                  title: 'Create Room',
                  subtitle: 'Choose the game and invite friends',
                  style: GameCardStyle.gold,
                  height: height,
                  onTap: () => _createRoom(context),
                ),
                const SizedBox(height: _gap),
                RoomCard(
                  picture: const Column(
                    children: [
                      Icon3D(
                        icon: Icons.vpn_key_rounded,
                        style: GameCardStyle.blue,
                        size: 84,
                      ),
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 250,
                          child: CodeBoxes(code: '123456'),
                        ),
                      ),
                    ],
                  ),
                  title: 'Join Room',
                  subtitle: "Enter your friend's 6-digit code",
                  style: GameCardStyle.blue,
                  height: height,
                  onTap: () => _joinRoom(context),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
