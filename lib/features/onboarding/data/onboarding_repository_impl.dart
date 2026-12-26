import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_assets.dart';
import '../domain/onboarding_item.dart';
import '../domain/onboarding_repository.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl(this._preferences);

  static const _completedKey = 'onboarding_completed';

  final SharedPreferencesWithCache _preferences;

  @override
  List<OnboardingItem> get items => const [
    OnboardingItem(
      type: OnboardingType.welcome,
      title: 'Tycoon Board',
      description: 'Build your city empire and\nbecome the richest player.',
      image: AppAssets.onboardingBoard,
    ),
    OnboardingItem(
      type: OnboardingType.multiplayer,
      title: 'Play Together',
      description: 'Challenge your friends or\nplay with players worldwide.',
      image: AppAssets.onboardingMultiplayer,
    ),
    OnboardingItem(
      type: OnboardingType.ai,
      title: 'Play with AI',
      description: 'Practice, learn strategies,\nand enjoy anytime, online.',
      image: AppAssets.onboardingAi,
    ),
  ];

  @override
  bool get isCompleted => _preferences.getBool(_completedKey) ?? false;

  @override
  Future<void> markCompleted() => _preferences.setBool(_completedKey, true);
}
