import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/ribbon_panel.dart';
import '../../../auth/domain/app_user.dart';
import '../../../game/domain/game_setup.dart';
import '../../../quick_play/presentation/widgets/pawns_illustration.dart';
import '../../../quick_play/presentation/widgets/setup_option.dart';
import '../../../quick_play/presentation/widgets/setup_section.dart';
import '../../domain/room_failure.dart';
import '../providers/room_providers.dart';
import '../widgets/multiplayer_scaffold.dart';
import 'lobby_page.dart';

/// Asks for the number of players, the rounds and the goal, and opens a room.
class CreateRoomPage extends ConsumerStatefulWidget {
  const CreateRoomPage({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends ConsumerState<CreateRoomPage> {
  static const _playerCounts = [2, 3, 4];

  int _playerCount = _playerCounts.first;
  int? _rounds = roundOptions.first;
  int _goal = netWorthGoalOptions.first;
  bool _isCreating = false;

  Future<void> _create() async {
    setState(() => _isCreating = true);
    try {
      final code = await ref
          .read(roomRepositoryProvider)
          .create(
            host: widget.user,
            playerCount: _playerCount,
            rounds: _rounds,
            netWorthGoal: _goal,
          );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => LobbyPage(user: widget.user, code: code),
        ),
      );
    } on RoomFailure catch (failure) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      showAppMessage(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // The room would be left without its host.
    canPop: !_isCreating,
    child: MultiplayerScaffold(
      title: 'Create Room',
      subtitle: 'Choose the game for you and your friends',
      footer: PrimaryButton(
        label: _isCreating ? 'Creating…' : 'Create Room',
        icon: _isCreating ? null : Icons.arrow_forward_rounded,
        onPressed: _isCreating ? null : _create,
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
          child: AbsorbPointer(
            absorbing: _isCreating,
            child: RibbonPanel(title: 'Game Setup', child: _buildOptions()),
          ),
        ),
      ),
    ),
  );

  Widget _buildOptions() => Column(
    children: [
      SetupSection(
        icon: Icons.groups_rounded,
        title: 'Select Players',
        options: [
          for (final count in _playerCounts)
            SetupOption(
              picture: PawnsIllustration(count: count),
              value: '$count',
              label: 'Players',
              isSelected: count == _playerCount,
              onTap: () => setState(() => _playerCount = count),
            ),
        ],
      ),
      const SizedBox(height: 14),
      SetupSection(
        icon: Icons.flag_rounded,
        title: 'Select Rounds',
        options: [
          for (final rounds in roundOptions)
            SetupOption(
              value: rounds == null ? null : '$rounds',
              label: rounds == null ? 'Unlimited' : 'Rounds',
              isSelected: rounds == _rounds,
              onTap: () => setState(() => _rounds = rounds),
            ),
        ],
      ),
      const SizedBox(height: 14),
      SetupSection(
        icon: Icons.emoji_events_rounded,
        title: 'Net Worth Goal',
        options: [
          for (final goal in netWorthGoalOptions)
            SetupOption(
              value: formatMoney(goal),
              label: 'Goal',
              isSelected: goal == _goal,
              onTap: () => setState(() => _goal = goal),
            ),
        ],
      ),
    ],
  );
}
