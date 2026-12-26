import 'package:material_ui/material_ui.dart';

import 'game_back_button.dart';

/// Back button with a centred page title.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Row(
      children: [
        GameBackButton(onPressed: () => Navigator.of(context).pop()),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        // Balances the back button so the title stays centred.
        const SizedBox(width: GameBackButton.size),
      ],
    ),
  );
}
