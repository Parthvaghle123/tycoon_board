import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/brand_logo.dart';
import '../../domain/onboarding_item.dart';
import 'onboarding_background.dart';
import 'onboarding_controls.dart';

class OnboardingSlide extends StatelessWidget {
  const OnboardingSlide({super.key, required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final isWelcome = item.type == OnboardingType.welcome;

    return OnboardingBackground(
      type: item.type,
      child: SafeArea(
        minimum: const EdgeInsets.only(top: 24),
        child: Padding(
          padding: const EdgeInsets.only(bottom: OnboardingControls.height),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final artwork = _Artwork(
                item: item,
                height: math.min(
                  constraints.maxHeight * 0.58,
                  constraints.maxWidth * 0.95,
                ),
              );
              final text = _SlideText(item: item);

              // Scrolls only when the content cannot fit, e.g. in landscape
              // or with a large system font.
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                    minWidth: constraints.maxWidth,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: isWelcome
                        ? [
                            Column(
                              children: [
                                const BrandLogo(width: 108),
                                const SizedBox(height: 4),
                                text,
                              ],
                            ),
                            artwork,
                          ]
                        : [artwork, text],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  const _SlideText({required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isWelcome = item.type == OnboardingType.welcome;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: isWelcome
                ? textTheme.displaySmall
                : textTheme.headlineMedium,
          ),
          SizedBox(height: isWelcome ? 4 : 12),
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.item, required this.height});

  final OnboardingItem item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      item.image,
      height: height,
      width: double.infinity,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );

    return switch (item.type) {
      OnboardingType.welcome => image,
      // The characters are cut off at the waist, so fade them into the page.
      OnboardingType.multiplayer => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.72, 0.98],
        ).createShader(bounds),
        child: image,
      ),
      OnboardingType.ai => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: image,
      ),
    };
  }
}
