import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_card.dart';
import '../../../auth/domain/app_user.dart';
import '../../../quick_play/presentation/widgets/pawns_illustration.dart';
import '../widgets/code_boxes.dart';
import '../widgets/how_it_works.dart';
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
    subtitle: 'Play online with friends',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final height = (constraints.maxHeight * 0.2).clamp(116.0, 150.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RoomCard(
                  picture: const SizedBox(
                    width: 120,
                    height: 100,
                    child: PawnsIllustration(count: 4),
                  ),
                  title: 'Create Room',
                  subtitle: 'Choose the game\nand invite friends',
                  style: GameCardStyle.purple,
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
                        size: 120,
                      ),
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 220,
                          child: CodeBoxes(code: '123456'),
                        ),
                      ),
                    ],
                  ),
                  title: 'Join Room',
                  subtitle: "Enter your friend's\n6-digit code",
                  style: GameCardStyle.blue,
                  height: height,
                  onTap: () => _joinRoom(context),
                ),
                const SizedBox(height: 32),
                const HowItWorks(),
              ],
            ),
          ),
        );
      },
    ),
  );
}
