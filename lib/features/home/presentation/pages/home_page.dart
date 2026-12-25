import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../auth/domain/app_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

/// Placeholder destination shown once the user is signed in.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isBusy = ref.watch(authControllerProvider).isBusy;
    final name = user.isGuest
        ? 'Guest'
        : user.displayName ?? user.email ?? 'Player';

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tycoon Board', style: textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(
                'Signed in as $name',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: isBusy
                    ? null
                    : ref.read(authControllerProvider.notifier).signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
