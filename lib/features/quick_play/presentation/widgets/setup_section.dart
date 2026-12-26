import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// A titled box with a row of choices.
class SetupSection extends StatelessWidget {
  const SetupSection({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
  });

  final IconData icon;
  final String title;
  final List<Widget> options;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0x66090C2C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.gold, size: 24),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (index, option) in options.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: option),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
