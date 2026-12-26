import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/room.dart';
import '../../domain/room_failure.dart';
import '../providers/room_providers.dart';
import 'code_boxes.dart';

/// Asks for a room code and joins that room. Closes with the code once [user]
/// has a seat in it.
class JoinRoomDialog extends ConsumerStatefulWidget {
  const JoinRoomDialog({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<JoinRoomDialog> createState() => _JoinRoomDialogState();
}

class _JoinRoomDialogState extends ConsumerState<JoinRoomDialog> {
  final _controller = TextEditingController();
  bool _isJoining = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = _controller.text;
    if (_isJoining) return;
    if (code.length < Room.codeLength) {
      setState(() => _error = 'Enter all ${Room.codeLength} digits.');
      return;
    }

    setState(() {
      _isJoining = true;
      _error = null;
    });
    try {
      await ref.read(roomRepositoryProvider).join(code, widget.user);
      if (mounted) Navigator.pop(context, code);
    } on RoomFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _error = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_isJoining,
      child: GamePopup(
        title: 'Join Room',
        onClose: () => Navigator.maybePop(context),
        child: Column(
          children: [
            Text('Enter the room code', style: textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(
              'Your friend sees it at the top of the lobby.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _buildCode(),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                _error ?? '',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  color: const Color(0xFFFF9A90),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: _isJoining ? 'Joining…' : 'Join',
              icon: _isJoining ? null : Icons.login_rounded,
              style: PrimaryButtonStyle.green,
              onPressed: _isJoining ? null : _join,
            ),
          ],
        ),
      ),
    );
  }

  /// The boxes show what is typed into the invisible field above them.
  Widget _buildCode() => Stack(
    children: [
      ListenableBuilder(
        listenable: _controller,
        builder: (_, _) => CodeBoxes(code: _controller.text, isEditing: true),
      ),
      Positioned.fill(
        child: Opacity(
          opacity: 0,
          alwaysIncludeSemantics: true,
          child: TextField(
            controller: _controller,
            autofocus: true,
            readOnly: _isJoining,
            showCursor: false,
            enableInteractiveSelection: false,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Room code'),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(Room.codeLength),
            ],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _join(),
          ),
        ),
      ),
    ],
  );
}
