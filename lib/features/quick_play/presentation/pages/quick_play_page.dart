import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_message.dart';
import '../../../../core/widgets/night_background.dart';
import '../../domain/quick_play_mode.dart';
import '../widgets/ai_play_card.dart';
import '../widgets/player_count_card.dart';

/// Lets the player choose an opponent: the AI or 2 to 4 players.
class QuickPlayPage extends StatelessWidget {
  const QuickPlayPage({super.key});

  static const _gap = 14.0;

  void _onModeSelected(BuildContext context, QuickPlayMode mode) {
    // TODO: Start a game in this mode once the game board exists.
    showAppMessage(context, '${mode.title} is coming soon.');
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // The cards have a fixed size, so limit how far the text can grow.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Scaffold(
          body: NightBackground(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    children: [
                      const _Header(),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              _buildCards(context, constraints.maxHeight),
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

  Widget _buildCards(BuildContext context, double maxHeight) {
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 16);
    final playerModes = QuickPlayMode.values.where(
      (mode) => mode != QuickPlayMode.ai,
    );

    // The AI banner takes whatever the three player cards leave over.
    final available =
        maxHeight -
        padding.vertical -
        _Divider.height -
        _gap * (playerModes.length - 1);
    final playerHeight = (available * 0.175).clamp(88.0, 128.0);
    final aiHeight = (available - playerHeight * playerModes.length).clamp(
      130.0,
      420.0,
    );

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        children: [
          AiPlayCard(
            height: aiHeight,
            onTap: () => _onModeSelected(context, QuickPlayMode.ai),
          ),
          const _Divider(),
          for (final (index, mode) in playerModes.indexed) ...[
            if (index > 0) const SizedBox(height: _gap),
            PlayerCountCard(
              mode: mode,
              height: playerHeight,
              onTap: () => _onModeSelected(context, mode),
            ),
          ],
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  static const height = 40.0;

  @override
  Widget build(BuildContext context) {
    const line = Expanded(child: Divider(color: AppColors.dotInactive));

    return SizedBox(
      height: height,
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'or choose players',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ),
          line,
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.divider),
            ),
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Quick Play',
                    style: textTheme.headlineMedium?.copyWith(height: 1.1),
                  ),
                ),
                Text(
                  'Choose how you want to play',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          // Balances the back button so the title stays centred.
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
