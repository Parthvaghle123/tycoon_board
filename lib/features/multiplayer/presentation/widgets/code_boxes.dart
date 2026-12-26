import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/room.dart';

/// A room code with every digit in its own box. Digits that are still missing
/// leave theirs empty.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({super.key, required this.code, this.isEditing = false});

  final String code;

  /// Marks the box of the next digit.
  final bool isEditing;

  @override
  Widget build(BuildContext context) => Semantics(
    label: isEditing ? null : 'Room code ${code.split('').join(' ')}',
    excludeSemantics: true,
    child: Row(
      children: [
        for (var i = 0; i < Room.codeLength; i++) ...[
          // A wider gap in the middle makes the code easier to read out.
          if (i > 0) SizedBox(width: i == Room.codeLength ~/ 2 ? 14 : 6),
          Expanded(child: _buildBox(context, i)),
        ],
      ],
    ),
  );

  Widget _buildBox(BuildContext context, int index) {
    final digit = index < code.length ? code[index] : null;
    final isNext = isEditing && index == code.length;

    return Container(
      height: 56,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: digit == null
              ? const [Color(0xFF12163A), Color(0xFF1C2250)]
              : const [Colors.white, Color(0xFFD9E2FF)],
        ),
        border: Border.all(
          color: isNext || digit != null
              ? AppColors.buttonRim
              : const Color(0xFF6D8AE6),
          width: isNext ? 3 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: digit == null
                ? const Color(0xFF0B0E2B)
                : AppColors.buttonEdge,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            digit ?? '',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(height: 1.1, color: const Color(0xFF26307A)),
          ),
        ),
      ),
    );
  }
}
