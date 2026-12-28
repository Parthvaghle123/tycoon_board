import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/domain/app_user.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/onboarding/presentation/providers/onboarding_providers.dart';
import '../features/settings/presentation/providers/button_sound_provider.dart';
import '../features/splash/presentation/pages/splash_page.dart';

class TycoonBoardApp extends StatelessWidget {
  const TycoonBoardApp({super.key, this.startUp});

  /// What the app needs before its first page. The splash screen waits for it,
  /// and no provider is read earlier.
  final Future<void>? startUp;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tycoon Board',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: _AppGate(startUp: startUp),
    );
  }
}

/// Picks the first screen: the splash screen, then onboarding, login or home.
class _AppGate extends ConsumerStatefulWidget {
  const _AppGate({this.startUp});

  final Future<void>? startUp;

  @override
  ConsumerState<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<_AppGate> {
  bool _isSplashOver = false;
  late bool _isStarted = widget.startUp == null;

  @override
  void initState() {
    super.initState();
    if (!_isStarted) _waitForStart();
  }

  Future<void> _waitForStart() async {
    await widget.startUp;
    if (mounted) setState(() => _isStarted = true);
  }

  @override
  Widget build(BuildContext context) {
    final splash = SplashPage(
      onFinished: () => setState(() => _isSplashOver = true),
    );
    // Buttons need to know this from the first page on.
    if (_isStarted) ref.watch(buttonSoundProvider);
    // Watched from the start, so that it loads during the splash screen.
    final auth = _isStarted
        ? ref.watch(authStateProvider)
        : const AsyncLoading<AppUser?>();

    final Widget page;
    if (!_isSplashOver || !_isStarted) {
      page = splash;
    } else if (!ref.watch(onboardingCompletedProvider)) {
      page = const OnboardingPage();
    } else {
      page = switch (auth) {
        AsyncValue(value: final user?) => HomePage(user: user),
        AsyncValue(hasValue: false, hasError: false) => splash,
        _ => const LoginPage(),
      };
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: page,
    );
  }
}
