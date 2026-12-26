import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/game_back_button.dart';
import '../../../../core/widgets/night_background.dart';

/// Night sky with a back button, title and subtitle above the [child], and an
/// optional [footer] that stays at the bottom.
class MultiplayerScaffold extends StatelessWidget {
  const MultiplayerScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // The boxes have a fixed size, so limit how far the text can grow.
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
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            GameBackButton(
                              onPressed: () => Navigator.maybePop(context),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      title,
                                      style: textTheme.headlineMedium?.copyWith(
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            // Balances the back button.
                            const SizedBox(width: GameBackButton.size),
                          ],
                        ),
                      ),
                      Expanded(child: child),
                      if (footer case final footer?)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                          child: footer,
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
}
