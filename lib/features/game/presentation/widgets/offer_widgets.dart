import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/primary_button.dart';

/// Dark rounded box for one piece of information.
class InfoPanel extends StatelessWidget {
  const InfoPanel({super.key, required this.child, this.borderColor});

  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0x80090C2C),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: borderColor ?? const Color(0x33FFFFFF),
        width: 1.5,
      ),
    ),
    child: child,
  );
}

/// An amount now and, after an arrow, what it will become.
class ChangeCard extends StatelessWidget {
  const ChangeCard({
    super.key,
    required this.leading,
    required this.label,
    required this.before,
    required this.after,
    this.isWarning = false,
  });

  final Widget leading;
  final String label;
  final int before;
  final int? after;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    const warning = Color(0xFFFF8F85);
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.titleMedium?.copyWith(height: 1.15);

    return InfoPanel(
      borderColor: isWarning ? warning : null,
      child: Row(
        children: [
          leading,
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.bodySmall?.copyWith(
                      height: 1.15,
                      color: isWarning ? warning : AppColors.textSecondary,
                    ),
                  ),
                  Row(
                    children: [
                      Text(formatMoney(before), style: valueStyle),
                      if (after case final after?) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          formatMoney(after),
                          style: valueStyle?.copyWith(
                            color: AppColors.buttonRim,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pass and accept buttons of an offer. They close the popup with false or
/// true.
class OfferButtons extends StatelessWidget {
  const OfferButtons({
    super.key,
    required this.acceptLabel,
    required this.acceptIcon,
    required this.canAccept,
  });

  final String acceptLabel;
  final IconData acceptIcon;
  final bool canAccept;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: PrimaryButton(
          label: 'Pass',
          icon: Icons.close_rounded,
          style: PrimaryButtonStyle.red,
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Opacity(
          opacity: canAccept ? 1 : 0.45,
          child: PrimaryButton(
            label: acceptLabel,
            icon: acceptIcon,
            style: PrimaryButtonStyle.green,
            onPressed: canAccept ? () => Navigator.pop(context, true) : null,
          ),
        ),
      ),
    ],
  );
}
