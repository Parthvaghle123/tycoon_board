import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/shared_preferences_provider.dart';
import '../../data/onboarding_repository_impl.dart';
import '../../domain/onboarding_item.dart';
import '../../domain/onboarding_repository.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => OnboardingRepositoryImpl(ref.watch(sharedPreferencesProvider)),
);

final onboardingItemsProvider = Provider<List<OnboardingItem>>(
  (ref) => ref.watch(onboardingRepositoryProvider).items,
);

/// Index of the onboarding page currently on screen.
final onboardingPageIndexProvider =
    NotifierProvider.autoDispose<OnboardingPageIndexNotifier, int>(
      OnboardingPageIndexNotifier.new,
    );

class OnboardingPageIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setPage(int index) => state = index;
}

/// Whether the user has finished onboarding; decides the app's first screen.
final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
      OnboardingCompletedNotifier.new,
    );

class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(onboardingRepositoryProvider).isCompleted;

  Future<void> complete() async {
    await ref.read(onboardingRepositoryProvider).markCompleted();
    state = true;
  }
}
