import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ribbon_panel.dart';
import '../../domain/onboarding_item.dart';
import 'onboarding_background.dart';
import 'onboarding_controls.dart';
import 'onboarding_features.dart';

/// Picture on top, and a gold-framed panel with the text below it.
class OnboardingSlide extends StatelessWidget {
  const OnboardingSlide({super.key, required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    return OnboardingBackground(
      type: item.type,
      child: SafeArea(
        minimum: const EdgeInsets.only(top: 16),
        child: Padding(
          padding: const EdgeInsets.only(bottom: OnboardingControls.height),
          child: LayoutBuilder(
            // Scrolls only when the content cannot fit, e.g. in landscape or
            // with a large system font.
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  minWidth: constraints.maxWidth,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Expanded(child: _Artwork(item: item)),
                      _buildPanel(context),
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

  Widget _buildPanel(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 480),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: RibbonPanel(
      title: item.title,
      child: Column(
        children: [
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(height: 1.3, color: Colors.white),
          ),
          const SizedBox(height: 14),
          OnboardingFeatures(type: item.type),
        ],
      ),
    ),
  );
}

/// Fills the space above the panel.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    // The characters are cut off at the waist, so they stand behind the panel.
    final isBehindPanel = item.type == OnboardingType.multiplayer;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 130),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 12,
            right: 12,
            top: 6,
            bottom: isBehindPanel ? -RibbonPanel.overhang - 12 : 6,
            child: Image.asset(
              item.image,
              alignment: isBehindPanel
                  ? Alignment.bottomCenter
                  : Alignment.center,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}
