import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/ribbon_panel.dart';
import '../../../auth/domain/app_user.dart';
import '../../../game/domain/game_setup.dart';
import '../../../game/presentation/pages/game_page.dart';
import '../../../profile/presentation/providers/stats_providers.dart';
import '../../../quick_play/domain/quick_play_mode.dart';
import '../../domain/room.dart';
import '../../domain/room_failure.dart';
import '../providers/room_providers.dart';
import '../widgets/code_boxes.dart';
import '../widgets/leave_room_dialog.dart';
import '../widgets/lobby_seat.dart';
import '../widgets/multiplayer_scaffold.dart';

/// Shows the room's code and who has joined. The game opens on every phone as
/// soon as all players are ready.
class LobbyPage extends ConsumerStatefulWidget {
  const LobbyPage({super.key, required this.user, required this.code});

  final AppUser user;
  final String code;

  @override
  ConsumerState<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends ConsumerState<LobbyPage> {
  /// Whether this page is about to be replaced or closed.
  bool _isDone = false;
  bool _isSending = false;

  void _onRoomChanged(Room? room) {
    if (_isDone) return;
    if (room?.playerWith(widget.user.id) == null) {
      _closePopups();
      _close('The host has closed the room.');
    } else if (room!.isStarted) {
      _isDone = true;
      _closePopups();
      _openGame(room);
    }
  }

  void _closePopups() {
    final page = ModalRoute.of(context);
    Navigator.popUntil(context, (route) => route == page);
  }

  void _close([String? message]) {
    setState(() => _isDone = true);
    if (message != null) showAppMessage(context, message);
    Navigator.pop(context);
  }

  void _openGame(Room room) {
    final setup = GameSetup(
      mode: switch (room.playerCount) {
        2 => QuickPlayMode.twoPlayers,
        3 => QuickPlayMode.threePlayers,
        _ => QuickPlayMode.fourPlayers,
      },
      rounds: room.rounds,
      netWorthGoal: room.netWorthGoal,
      match: ref.read(roomRepositoryProvider).matchOf(room, widget.user.id),
    );
    final stats = ref.read(gameStatsProvider.notifier);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GamePage(setup: setup, onFinished: stats.record),
      ),
    );
  }

  Future<void> _toggleReady(bool isReady) async {
    setState(() => _isSending = true);
    try {
      await ref
          .read(roomRepositoryProvider)
          .setReady(widget.code, widget.user.id, isReady: isReady);
    } on RoomFailure catch (failure) {
      if (mounted) showAppMessage(context, failure.message);
    }
    if (mounted) setState(() => _isSending = false);
  }

  Future<void> _confirmLeave(Room? room) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => LeaveRoomDialog(isHost: room?.hostId == widget.user.id),
    );
    if (!(leave ?? false) || !mounted || _isDone) return;
    unawaited(
      ref
          .read(roomRepositoryProvider)
          .leave(widget.code, widget.user.id)
          .catchError(
            (Object error) => debugPrint('Leaving the room failed: $error'),
          ),
    );
    _close();
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (mounted) showAppMessage(context, 'Room code copied.');
  }

  @override
  Widget build(BuildContext context) {
    final provider = roomProvider(widget.code);
    ref.listen(provider, (_, next) {
      if (next case AsyncData(:final value)) _onRoomChanged(value);
    });
    final state = ref.watch(provider);
    final room = state.value;

    return PopScope(
      canPop: _isDone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(room);
      },
      child: MultiplayerScaffold(
        title: 'Lobby',
        subtitle: 'Share the code with your friends',
        footer: room == null ? null : _buildFooter(room),
        child: room == null
            ? Center(
                child: state.hasError
                    ? Text(
                        'The room could not be loaded.',
                        style: Theme.of(context).textTheme.titleMedium,
                      )
                    : const CircularProgressIndicator(color: AppColors.gold),
              )
            : _buildRoom(room),
      ),
    );
  }

  Widget _buildRoom(Room room) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
    child: Column(
      children: [
        RibbonPanel(
          title: 'Room Code',
          child: Column(
            children: [
              CodeBoxes(code: room.code),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Copy Code',
                icon: Icons.copy_rounded,
                width: 190,
                onPressed: _copyCode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            children: [
              Row(
                children: [
                  _Fact(
                    icon: Icons.groups_rounded,
                    label: 'Players',
                    value: '${room.players.length} / ${room.playerCount}',
                  ),
                  const SizedBox(width: 8),
                  _Fact(
                    icon: Icons.flag_rounded,
                    label: 'Rounds',
                    value: '${room.rounds ?? '∞'}',
                  ),
                  const SizedBox(width: 8),
                  _Fact(
                    icon: Icons.emoji_events_rounded,
                    label: 'Goal',
                    value: formatMoney(room.netWorthGoal),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var seat = 0; seat < room.playerCount; seat++) ...[
                if (seat > 0) const SizedBox(height: 9),
                _buildSeat(room, seat),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildSeat(Room room, int seat) {
    final player = room.playerAt(seat);
    return LobbySeat(
      seat: seat,
      player: player,
      isHost: player?.id == room.hostId,
      isViewer: player?.id == widget.user.id,
    );
  }

  Widget _buildFooter(Room room) {
    final isReady = room.playerWith(widget.user.id)?.isReady ?? false;
    final missing = room.playerCount - room.players.length;
    final waiting = room.players.where((player) => !player.isReady);

    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            switch (missing) {
              _ when !isReady => 'The game starts when everyone is ready.',
              0 =>
                'Waiting for '
                    '${waiting.map((player) => player.name).join(', ')}…',
              1 => 'Waiting for 1 more player…',
              _ => 'Waiting for $missing more players…',
            },
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: AppColors.buttonRim),
          ),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: isReady ? 'Not Ready' : 'Ready for Game',
          icon: isReady ? Icons.close_rounded : Icons.check_rounded,
          style: isReady ? PrimaryButtonStyle.red : PrimaryButtonStyle.green,
          onPressed: _isSending || _isDone
              ? null
              : () => _toggleReady(!isReady),
        ),
      ],
    );
  }
}

/// One of the game's settings.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xB3090C2C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x40FFFFFF), width: 1.5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Icon(icon, color: AppColors.gold, size: 24),
              const SizedBox(width: 7),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodySmall),
                  Text(
                    value,
                    style: textTheme.titleMedium?.copyWith(height: 1.15),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
