import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/onboarding_providers.dart';
import '../widgets/onboarding_controls.dart';
import '../widgets/onboarding_slide.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _pageController = PageController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode every illustration up front so swiping never shows a blank slide.
    for (final item in ref.read(onboardingItemsProvider)) {
      precacheImage(AssetImage(item.image), context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() => _pageController.nextPage(
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeInOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(onboardingItemsProvider);
    final index = ref.watch(onboardingPageIndexProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: items.length,
              onPageChanged: ref
                  .read(onboardingPageIndexProvider.notifier)
                  .setPage,
              itemBuilder: (_, i) => OnboardingSlide(item: items[i]),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: OnboardingControls(
                  pageCount: items.length,
                  currentPage: index,
                  onNext: _onNext,
                  onGetStarted: ref
                      .read(onboardingCompletedProvider.notifier)
                      .complete,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
