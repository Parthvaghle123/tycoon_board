import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_sounds.dart';

/// One option with a 3D switch. A tap anywhere on the row flips it.
class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    super.key,
    required this.icon,
    required this.colors,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final List<Color> colors;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: Material(
        color: const Color(0xB30C0F30),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0x33FFFFFF), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          enableFeedback: false,
          onTap: GameSounds.onTap(() => onChanged(!value)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _buildIcon(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                _Switch(isOn: value),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildIcon() => Container(
    width: 42,
    height: 42,
    margin: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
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
    child: Icon(icon, color: Colors.white, size: 25),
  );
}

class _Switch extends StatelessWidget {
  const _Switch({required this.isOn});

  static const _duration = Duration(milliseconds: 180);

  final bool isOn;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: _duration,
    width: 66,
    height: 34,
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: Colors.white, width: 2),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isOn
            ? const [Color(0xFF1F9E4B), Color(0xFF5BD67A)]
            : const [Color(0xFF3A4068), Color(0xFF6A7199)],
      ),
      boxShadow: [
        BoxShadow(
          color: isOn ? const Color(0xFF0F5A2A) : const Color(0xFF10132F),
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: AnimatedAlign(
      duration: _duration,
      curve: Curves.easeOut,
      alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFCFD5EC)],
          ),
          boxShadow: [
            BoxShadow(color: Color(0x66000000), offset: Offset(0, 1.5)),
          ],
        ),
      ),
    ),
  );
}
