import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

/// Page dots and the primary button. On the last page the dots move above the
/// button, which widens from "Next" into "Get Started".
class OnboardingControls extends StatelessWidget {
  const OnboardingControls({
    super.key,
    required this.pageCount,
    required this.currentPage,
    required this.onNext,
    required this.onGetStarted,
  });

  /// Space slides must keep free at the bottom, excluding the safe area.
  static const height = 128.0;

  static const _duration = Duration(milliseconds: 300);
  static const _curve = Curves.easeInOut;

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
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: _duration,
              curve: _curve,
              alignment: isLast
                  ? Alignment.topCenter
                  : const Alignment(-0.7, 1),
              child: AnimatedContainer(
                duration: _duration,
                curve: _curve,
                height: isLast
                    ? 20
                    : PrimaryButton.faceHeight + PrimaryButton.depth,
                // Centre the dots on the button's face, not its 3D edge.
                padding: EdgeInsets.only(
                  bottom: isLast ? 0 : PrimaryButton.depth,
                ),
                child: _PageDots(count: pageCount, current: currentPage),
              ),
            ),
            AnimatedAlign(
              duration: _duration,
              curve: _curve,
              alignment: isLast
                  ? Alignment.bottomCenter
                  : Alignment.bottomRight,
              child: PrimaryButton(
                width: isLast ? 240 : 140,
                label: isLast ? 'Get Started' : 'Next',
                icon: isLast ? null : Icons.arrow_forward_rounded,
                onPressed: isLast ? onGetStarted : onNext,
              ),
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
              duration: OnboardingControls._duration,
              width: 10,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == current ? Colors.white : AppColors.dotInactive,
              ),
            ),
        ],
      ),
    );
  }
}
