import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ribbon_panel.dart';

/// The three steps to a game with friends.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key});

  static const _steps = [
    (
      Icons.meeting_room_rounded,
      [Color(0xFFB58CFF), Color(0xFF6A35D9)],
      'Open\na room',
    ),
    (
      Icons.share_rounded,
      [Color(0xFF7CC4FF), Color(0xFF1B5FD0)],
      'Share\nthe code',
    ),
    (
      Icons.check_rounded,
      [Color(0xFF6FE08A), Color(0xFF1F9E4B)],
      'Tap Ready\nand play',
    ),
  ];

  @override
  Widget build(BuildContext context) => RibbonPanel(
    title: 'How it Works',
    isCompact: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, (icon, colors, label)) in _steps.indexed) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.gold,
                  size: 28,
                ),
              ),
            Expanded(child: _buildStep(context, icon, colors, label)),
          ],
        ],
      ),
    ),
  );

  Widget _buildStep(
    BuildContext context,
    IconData icon,
    List<Color> colors,
    String label,
  ) => Column(
    children: [
      Container(
        width: 52,
        height: 52,
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white, width: 2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(colors.last, Colors.black, 0.5)!,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 29),
      ),
      const SizedBox(height: 6),
      Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontSize: 14, height: 1.15),
      ),
    ],
  );
}
