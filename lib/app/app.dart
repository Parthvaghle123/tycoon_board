import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/onboarding/presentation/providers/onboarding_providers.dart';

class TycoonBoardApp extends StatelessWidget {
  const TycoonBoardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tycoon Board',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const _AppGate(),
    );
  }
}

/// Picks the first screen: onboarding, then login, then home.
class _AppGate extends ConsumerWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget page;
    if (!ref.watch(onboardingCompletedProvider)) {
      page = const OnboardingPage();
    } else {
      page = switch (ref.watch(authStateProvider)) {
        AsyncValue(value: final user?) => HomePage(user: user),
        AsyncValue(hasValue: false, hasError: false) => const Scaffold(),
        _ => const LoginPage(),
      };
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: page,
    );
  }
}
