import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

/// Page dots above the button that leads to the next page or into the app.
class OnboardingControls extends StatelessWidget {
  const OnboardingControls({
    super.key,
    required this.pageCount,
    required this.currentPage,
    required this.onNext,
    required this.onGetStarted,
  });

  /// Space slides must keep free at the bottom, excluding the safe area.
  static const height = 120.0;

  final int pageCount;
  final int currentPage;
  final VoidCallback onNext;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final isLast = currentPage == pageCount - 1;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _PageDots(count: pageCount, current: currentPage),
            PrimaryButton(
              label: isLast ? 'Get Started' : 'Next',
              icon: isLast
                  ? Icons.play_arrow_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: isLast ? onGetStarted : onNext,
            ),
          ],
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${current + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: i == current ? 30 : 12,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: i == current ? AppColors.gold : AppColors.dotInactive,
                border: Border.all(
                  color: i == current ? Colors.white : Colors.white38,
                  width: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
