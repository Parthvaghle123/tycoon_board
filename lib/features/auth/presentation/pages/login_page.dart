import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/night_background.dart';
import '../providers/auth_providers.dart';
import '../widgets/google_logo.dart';
import '../widgets/social_button.dart';

class LoginPage extends ConsumerWidget {
  const LoginPage({super.key});

  /// Approximate height of everything except the artwork.
  static const _contentHeight = 452.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authControllerProvider, (_, next) {
      if (next.message case final message?) _showMessage(context, message);
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: NightBackground(
          child: SafeArea(
            minimum: const EdgeInsets.only(top: 20, bottom: 20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final artworkHeight = math.min(
                  constraints.maxWidth * 0.84,
                  (constraints.maxHeight - _contentHeight).clamp(110.0, 420.0),
                );

                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      minWidth: constraints.maxWidth,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _Header(),
                        _BoardArtwork(height: artworkHeight),
                        _SignInOptions(
                          onApplePressed: () => _showMessage(
                            context,
                            'Apple Sign-In is coming soon.',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const BrandLogo(width: 84),
      Text('Tycoon Board', style: Theme.of(context).textTheme.displaySmall),
    ],
  );
}

/// The game board, which rises into place when the page opens.
class _BoardArtwork extends StatelessWidget {
  const _BoardArtwork({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 32 * (1 - value)),
          child: child,
        ),
      ),
      child: Image.asset(
        AppAssets.onboardingBoard,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _SignInOptions extends ConsumerWidget {
  const _SignInOptions({required this.onApplePressed});

  final VoidCallback onApplePressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);
    VoidCallback? whenIdle(VoidCallback action) => auth.isBusy ? null : action;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            Text('Welcome Back', style: textTheme.headlineMedium),
            Text(
              'Sign in to continue playing',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            SocialButton(
              icon: const GoogleLogo(),
              label: 'Continue with Google',
              isLoading: auth.inProgress == AuthAction.google,
              onPressed: whenIdle(controller.signInWithGoogle),
            ),
            const SizedBox(height: 12),
            SocialButton(
              icon: const Icon(Icons.apple, color: Colors.black, size: 30),
              label: 'Continue with Apple',
              onPressed: whenIdle(onApplePressed),
            ),
            const SizedBox(height: 10),
            const _OrDivider(),
            const SizedBox(height: 10),
            SocialButton(
              icon: const Icon(Icons.person_rounded, color: Colors.white),
              label: 'Continue as Guest',
              isPrimary: true,
              isLoading: auth.inProgress == AuthAction.guest,
              onPressed: whenIdle(controller.signInAsGuest),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(child: Divider(color: AppColors.divider));
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or', style: Theme.of(context).textTheme.bodyLarge),
        ),
        line,
      ],
    );
  }
}
